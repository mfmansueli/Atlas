//
//  ReviewerFilePush.swift
//  Atlas
//

import Foundation

/// The upload of a file for the reviewer (`appStoreReviewAttachments`). Its
/// queued request is the reservation with, under `atlas`, the file on this
/// Mac, its MD5 and the version it's for: the App Review details it belongs
/// to may be made earlier in the same push, so they're looked up then.
///
/// The push reads the files the version has: the same one already up counts
/// as done (a push that stopped after it), and a reservation an earlier try
/// left open is deleted. Then it reserves the file, uploads its parts,
/// commits it with its checksum and waits for Apple's processing.
struct ReviewerFilePush: Hashable, Sendable {
    static let type = "appStoreReviewAttachments"
    static let collectionPath = "/v1/appStoreReviewAttachments"
    static let fileKey = "atlas"
    static let pollInterval: Duration = .seconds(2)
    static let timeout: Duration = .seconds(180)

    /// The version, or a next version's placeholder.
    var versionID: String
    var fileName: String
    var fileSize: Int
    /// The copy in Atlas's own folder.
    var path: String
    /// MD5, lowercase hex.
    var checksum: String

    init(versionID: String, fileName: String, fileSize: Int, path: String, checksum: String) {
        self.versionID = versionID
        self.fileName = fileName
        self.fileSize = fileSize
        self.path = path
        self.checksum = checksum
    }

    /// The step a queued change carries; nil for any other request.
    init?(_ request: PushRequest) {
        guard request.method == .post, request.path == Self.collectionPath,
              let body = request.body.flatMap({ try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }),
              let own = body[Self.fileKey] as? [String: Any], let path = own["file"] as? String, let versionID = own["version"] as? String,
              let attributes = (body["data"] as? [String: Any])?["attributes"] as? [String: Any],
              let fileName = attributes["fileName"] as? String, let fileSize = attributes["fileSize"] as? Int
        else { return nil }
        self.init(versionID: versionID, fileName: fileName, fileSize: fileSize, path: path, checksum: own["checksum"] as? String ?? "")
    }

    /// The reservation with the file and its version added, for the queue.
    var request: PushRequest {
        Self.request(.post, Self.collectionPath, [
            "data": ["type": Self.type, "attributes": ["fileName": fileName, "fileSize": fileSize]],
            Self.fileKey: ["file": path, "checksum": checksum, "version": versionID],
        ])
    }

    /// The `POST` Apple gets.
    func reservation(detailID: String, fileSize: Int) -> PushRequest {
        Self.request(.post, Self.collectionPath, [
            "data": [
                "type": Self.type,
                "attributes": ["fileName": fileName, "fileSize": fileSize],
                "relationships": ["appStoreReviewDetail": ["data": ["type": "appStoreReviewDetails", "id": detailID]]],
            ],
        ])
    }

    /// `PATCH …/{id}`: every part is up; here's its MD5.
    static func commit(id: String, checksum: String) -> PushRequest {
        request(.patch, "\(collectionPath)/\(id)", [
            "data": ["type": type, "id": id, "attributes": ["uploaded": true, "sourceFileChecksum": checksum]],
        ])
    }

    static func delete(id: String) -> PushRequest {
        PushRequest(method: .delete, path: "\(collectionPath)/\(id)", body: nil)
    }

    /// The version's App Review details, only their ID: the contact and the
    /// demo account in them aren't needed here.
    static func detailPath(versionID: String) -> String {
        "/v1/appStoreVersions/\(versionID)/appStoreReviewDetail?fields%5BappStoreReviewDetails%5D=appStoreVersion"
    }

    static func listPath(detailID: String) -> String {
        "/v1/appStoreReviewDetails/\(detailID)/appStoreReviewAttachments?\(fields)&limit=200"
    }

    private static func statusPath(id: String) -> String { "\(collectionPath)/\(id)?\(fields)" }

    private static let fields = "fields%5BappStoreReviewAttachments%5D=fileName,fileSize,sourceFileChecksum,assetDeliveryState"

    private static func request(_ method: PushRequest.Method, _ path: String, _ body: [String: Any]) -> PushRequest {
        let data = try? JSONSerialization.data(withJSONObject: body, options: [.sortedKeys, .withoutEscapingSlashes])
        return PushRequest(method: method, path: path, body: data)
    }

    // MARK: - Sending

    /// Uploads the file and returns its ID once Apple has processed it.
    @MainActor
    @discardableResult
    func send(
        via transport: any PushTransport,
        readFile: (String) throws -> Data = { try Data(contentsOf: URL(fileURLWithPath: $0), options: .mappedIfSafe) },
        sleep: (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
        note: (AppStoreConnectRateLimit?) -> Void = { _ in },
        progress: (String) -> Void = { _ in }
    ) async throws -> String {
        guard let uploads = transport as? any ScreenshotUploadTransport else { throw ReviewerFilePushError.cannotUpload }
        guard let data = try? readFile(path) else { throw ReviewerFilePushError.fileMissing(fileName: fileName) }
        let checksum = ScreenshotPNG.checksum(data)
        let detailID = try await detailID(via: transport, note: note)
        for file in try await uploaded(detailID: detailID, via: transport, note: note) {
            if file.checksum == checksum, !file.isFailed {
                try await waitUntilProcessed(file.id, via: transport, sleep: sleep, note: note)
                return file.id
            }
            if file.isAbandoned, file.fileName == fileName, file.fileSize == data.count { try await delete(file.id, via: transport, note: note) }
        }
        let reserved = try await transport.send(reservation(detailID: detailID, fileSize: data.count))
        note(reserved.rateLimit)
        let (id, operations) = try PurchaseReviewScreenshotPush.reservation(in: reserved.data)
        for (index, operation) in operations.enumerated() {
            progress(String(
                localized: "Pushing “\(fileName)” · part \(index + 1) of \(operations.count)", comment: "kind:progress · a file for the reviewer"
            ))
            try await uploads.upload(operation, data: data) { _ in }
        }
        try await note(transport.send(Self.commit(id: id, checksum: checksum)).rateLimit)
        progress(String(localized: "Apple is processing “\(fileName)”", comment: "kind:progress · a file for the reviewer"))
        try await waitUntilProcessed(id, via: transport, sleep: sleep, note: note)
        return id
    }

    @MainActor
    private func detailID(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void) async throws -> String {
        do {
            let response = try await transport.fetch(Self.detailPath(versionID: versionID))
            note(response.rateLimit)
            if let id = Self.resource(in: response.data)?["id"] as? String { return id }
        } catch AppStoreConnectError.notFound {
            // The version has none.
        }
        throw ReviewerFilePushError.noContact
    }

    @MainActor
    private func uploaded(
        detailID: String, via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> [ReviewerFileUpload] {
        let response = try await transport.fetch(Self.listPath(detailID: detailID))
        note(response.rateLimit)
        let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
        return (object?["data"] as? [[String: Any]] ?? []).compactMap(ReviewerFileUpload.init)
    }

    @MainActor
    private func delete(_ id: String, via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void) async throws {
        do {
            try await note(transport.send(Self.delete(id: id)).rateLimit)
        } catch AppStoreConnectError.notFound {
            // Already gone.
        }
    }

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
            if let upload, upload.isFailed { throw ReviewerFilePushError.refused(fileName: fileName, details: upload.problem) }
            guard waited < Self.timeout else { throw ReviewerFilePushError.timedOut(fileName: fileName) }
            try await sleep(Self.pollInterval)
            waited += Self.pollInterval
        }
    }

    private static func resource(in data: Data) -> [String: Any]? {
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        return object?["data"] as? [String: Any]
    }
}
