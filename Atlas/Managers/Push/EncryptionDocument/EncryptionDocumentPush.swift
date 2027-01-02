//
//  EncryptionDocumentPush.swift
//  Atlas
//

import Foundation

/// The upload of an encryption declaration's document
/// (`appEncryptionDeclarationDocuments`). Its queued request is the
/// reservation with, under `atlas`, the file on this Mac and its MD5; a
/// declaration made earlier in the same push is a `{createdID:…}`.
///
/// A declaration takes one document and Apple deletes none. So the push
/// reads the one it has first: the same file counts as done, one whose
/// upload stopped is finished with this file, and any other is left alone.
/// Then it reserves the file, uploads its parts, commits it with its
/// checksum and waits for Apple's processing.
struct EncryptionDocumentPush: Hashable, Sendable {
    static let type = "appEncryptionDeclarationDocuments"
    static let collectionPath = "/v1/appEncryptionDeclarationDocuments"
    static let relationship = "appEncryptionDeclaration"
    static let fileKey = "atlas"
    static let pollInterval: Duration = .seconds(2)
    static let timeout: Duration = .seconds(180)

    /// The declaration, or the placeholder of one the push makes.
    var declarationID: String
    var file: ChosenReviewerFile

    init(declarationID: String, file: ChosenReviewerFile) {
        self.declarationID = declarationID
        self.file = file
    }

    /// The step a queued change carries; nil for any other request.
    init?(_ request: PushRequest) {
        guard request.method == .post, request.path == Self.collectionPath,
              let body = request.body.flatMap({ try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }),
              let own = body[Self.fileKey] as? [String: Any], let path = own["file"] as? String,
              let data = body["data"] as? [String: Any], let attributes = data["attributes"] as? [String: Any],
              let fileName = attributes["fileName"] as? String, let fileSize = attributes["fileSize"] as? Int,
              let declaration = (data["relationships"] as? [String: Any])?[Self.relationship] as? [String: Any],
              let declarationID = (declaration["data"] as? [String: Any])?["id"] as? String
        else { return nil }
        self.init(declarationID: declarationID, file: ChosenReviewerFile(
            id: own["id"] as? String ?? path, fileName: fileName, fileSize: fileSize, checksum: own["checksum"] as? String ?? "", path: path
        ))
    }

    /// The reservation with the file added, for the queue.
    var request: PushRequest {
        var body = reservationBody(fileSize: file.fileSize)
        body[Self.fileKey] = ["id": file.id, "file": file.path, "checksum": file.checksum]
        return Self.request(.post, Self.collectionPath, body)
    }

    /// The `POST` Apple gets.
    func reservation(fileSize: Int) -> PushRequest {
        Self.request(.post, Self.collectionPath, reservationBody(fileSize: fileSize))
    }

    /// `PATCH …/{id}`: every part is up; here's its MD5.
    static func commit(id: String, checksum: String) -> PushRequest {
        request(.patch, "\(collectionPath)/\(id)", [
            "data": ["type": type, "id": id, "attributes": ["uploaded": true, "sourceFileChecksum": checksum]],
        ])
    }

    /// The document the declaration has: a 404 without one.
    static func currentPath(declarationID: String) -> String {
        "/v1/\(AppInformationChangeBuilder.encryptionDeclarationType)/\(declarationID)/appEncryptionDeclarationDocument?\(fields),uploadOperations"
    }

    static func statusPath(id: String) -> String { "\(collectionPath)/\(id)?\(fields)" }

    private static let fields = "fields%5BappEncryptionDeclarationDocuments%5D=fileName,fileSize,sourceFileChecksum,assetDeliveryState"

    private func reservationBody(fileSize: Int) -> [String: Any] {
        [
            "data": [
                "type": Self.type,
                "attributes": ["fileName": file.fileName, "fileSize": fileSize],
                "relationships": [
                    Self.relationship: ["data": ["type": AppInformationChangeBuilder.encryptionDeclarationType, "id": declarationID]],
                ],
            ],
        ]
    }

    private static func request(_ method: PushRequest.Method, _ path: String, _ body: [String: Any]) -> PushRequest {
        let data = try? JSONSerialization.data(withJSONObject: body, options: [.sortedKeys, .withoutEscapingSlashes])
        return PushRequest(method: method, path: path, body: data)
    }

    // MARK: - Sending

    /// Uploads the file and returns its ID once Apple has it.
    @MainActor
    @discardableResult
    func send(
        via transport: any PushTransport,
        readFile: (String) throws -> Data = { try Data(contentsOf: URL(fileURLWithPath: $0), options: .mappedIfSafe) },
        sleep: (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
        note: (AppStoreConnectRateLimit?) -> Void = { _ in },
        progress: (String) -> Void = { _ in }
    ) async throws -> String {
        guard let uploads = transport as? any ScreenshotUploadTransport else { throw EncryptionDocumentPushError.cannotUpload }
        guard let data = try? readFile(file.path) else { throw EncryptionDocumentPushError.fileMissing(fileName: file.fileName) }
        let checksum = ScreenshotPNG.checksum(data)
        let reserved: Data
        if let current = try await currentDocument(via: transport, note: note) {
            if current.upload.checksum == checksum, !current.upload.isFailed, !current.upload.isAbandoned {
                try await waitUntilProcessed(current.upload.id, via: transport, sleep: sleep, note: note)
                return current.upload.id
            }
            guard current.upload.isAbandoned, current.upload.fileSize == data.count, current.upload.fileName == file.fileName else {
                throw EncryptionDocumentPushError.hasAnother(fileName: current.upload.fileName)
            }
            reserved = current.data
        } else {
            let response = try await transport.send(reservation(fileSize: data.count))
            note(response.rateLimit)
            reserved = response.data
        }
        let (id, operations) = try PurchaseReviewScreenshotPush.reservation(in: reserved)
        for (index, operation) in operations.enumerated() {
            progress(String(
                localized: "Pushing “\(file.fileName)” · part \(index + 1) of \(operations.count)", comment: "kind:progress · a file for the reviewer"
            ))
            try await uploads.upload(operation, data: data) { _ in }
        }
        try await note(transport.send(Self.commit(id: id, checksum: checksum)).rateLimit)
        progress(String(localized: "Apple is processing “\(file.fileName)”", comment: "kind:progress · a file for the reviewer"))
        try await waitUntilProcessed(id, via: transport, sleep: sleep, note: note)
        return id
    }

    @MainActor
    private func currentDocument(
        via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> (upload: ReviewerFileUpload, data: Data)? {
        do {
            let response = try await transport.fetch(Self.currentPath(declarationID: declarationID))
            note(response.rateLimit)
            return Self.resource(in: response.data).flatMap(ReviewerFileUpload.init).map { ($0, response.data) }
        } catch AppStoreConnectError.notFound {
            return nil
        }
    }

    /// Until Apple has processed it. One that arrived whole and is still
    /// being processed after `timeout` is Apple's: the page says so.
    @MainActor
    private func waitUntilProcessed(
        _ id: String,
        via transport: any PushTransport,
        sleep: (Duration) async throws -> Void,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws {
        var waited: Duration = .zero
        while true {
            let response = try await transport.fetch(Self.statusPath(id: id))
            note(response.rateLimit)
            let upload = Self.resource(in: response.data).flatMap(ReviewerFileUpload.init)
            if upload?.isComplete == true { return }
            if upload?.isFailed == true { throw EncryptionDocumentPushError.refused(fileName: file.fileName) }
            guard waited < Self.timeout else {
                if upload?.state == "UPLOAD_COMPLETE" { return }
                throw EncryptionDocumentPushError.timedOut(fileName: file.fileName)
            }
            try await sleep(Self.pollInterval)
            waited += Self.pollInterval
        }
    }

    private static func resource(in data: Data) -> [String: Any]? {
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        return object?["data"] as? [String: Any]
    }
}
