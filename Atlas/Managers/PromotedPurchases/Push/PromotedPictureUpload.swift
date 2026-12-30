//
//  PromotedPictureUpload.swift
//  Atlas
//

import Foundation

/// Sends a purchase's picture into its version that takes edits: reserves
/// it, uploads its parts, says it's all there and waits for Apple's
/// processing, then deletes the pictures that version had before. A push
/// that stopped half way goes on with what it reserved, so nothing is
/// uploaded twice.
@MainActor
struct PromotedPictureUpload {
    let push: PromotedPicturePush
    let transport: any PushTransport
    /// The picture this change reserved in a push before.
    var reservedID: String?
    var readFile: (String) throws -> Data = { try Data(contentsOf: URL(fileURLWithPath: $0)) }
    var sleep: (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    var note: (AppStoreConnectRateLimit?) -> Void = { _ in }
    var progress: (String) -> Void = { _ in }
    /// Hears of the picture's ID as soon as Apple reserves it.
    var reserved: (String) -> Void = { _ in }

    /// Returns the picture's ID and whether Apple had rejected the version
    /// it went into.
    func send(versionID: String) async throws -> (pictureID: String, wasRejected: Bool) {
        let versions = try await PromotedPurchasesLoader(transport: transport).versions(of: push.owner)
        let version = versions.first { $0.id == versionID }
        let earlier = version?.pictures ?? []
        // A new version's pictures can be the App Store's own: those stay.
        let kept = Set(versions.filter { $0.id != versionID }.flatMap(\.pictures).map(\.id))
        let removable = earlier.map(\.id).filter { !kept.contains($0) }
        let pictureID = try await uploaded(versionID: versionID, earlier: earlier, removable: removable)
        for id in removable where id != pictureID {
            try await remove(id)
        }
        return (pictureID, version?.stage == .rejected)
    }

    private func uploaded(versionID: String, earlier: [PurchasePicture], removable: [String]) async throws -> String {
        if let reservedID, let picture = earlier.first(where: { $0.id == reservedID }) {
            if picture.delivery == "COMPLETE" { return reservedID }
            if picture.delivery == "UPLOAD_COMPLETE" {
                try await waitUntilProcessed(reservedID)
                return reservedID
            }
            // Reserved and never finished: it starts again.
            try await remove(reservedID)
        }
        guard let uploads = transport as? any ScreenshotUploadTransport else { throw PromotedPushError.cannotUpload }
        let data: Data
        do {
            data = try readFile(push.path)
        } catch {
            throw PromotedPushError.fileMissing(fileName: push.fileName)
        }
        var sized = push
        sized.fileSize = data.count
        let (id, operations) = try await reserve(sized, versionID: versionID, removable: removable.filter { $0 != reservedID })
        reserved(id)
        for (index, operation) in operations.enumerated() {
            progress(String(localized: "Pushing the picture · part \(index + 1) of \(operations.count)", comment: "kind:progress-step · a promoted purchase"))
            try await uploads.upload(operation, data: data) { _ in }
        }
        try await note(transport.send(sized.commit(id: id)).rateLimit)
        progress(String(localized: "Apple is processing the picture", comment: "kind:progress-step · a promoted purchase"))
        try await waitUntilProcessed(id)
        return id
    }

    /// Reserves the picture beside the ones there; when App Store Connect
    /// takes only one, those go first.
    private func reserve(
        _ push: PromotedPicturePush, versionID: String, removable: [String]
    ) async throws -> (id: String, operations: [ScreenshotUploadOperation]) {
        let response: AppStoreConnectResponse
        do {
            response = try await transport.send(push.reservation(versionID: versionID))
        } catch let error as AppStoreConnectError where !removable.isEmpty && Self.isRefusal(error) {
            for id in removable { try await remove(id) }
            response = try await transport.send(push.reservation(versionID: versionID))
        }
        note(response.rateLimit)
        return try PurchaseReviewScreenshotPush.reservation(in: response.data)
    }

    private func remove(_ id: String) async throws {
        do {
            try await note(transport.send(push.delete(id: id)).rateLimit)
        } catch AppStoreConnectError.notFound {
            // Already gone.
        }
    }

    private func waitUntilProcessed(_ id: String) async throws {
        var waited: Duration = .zero
        while true {
            let response = try await transport.fetch("\(push.owner.kind.imagesPath)/\(id)")
            note(response.rateLimit)
            let resource = RetentionJSON.object(response.data)?["data"] as? [String: Any] ?? [:]
            let delivery = RetentionJSON.attributes(of: resource)["assetDeliveryState"] as? [String: Any]
            switch delivery?["state"] as? String {
            case "COMPLETE":
                return
            case "FAILED":
                let errors = delivery?["errors"] as? [[String: Any]] ?? []
                let details = errors.compactMap { ($0["description"] ?? $0["code"]) as? String }.joined(separator: " ")
                throw PromotedPushError.refused(fileName: push.fileName, details: details.isEmpty ? nil : details)
            default:
                guard waited < PromotedPicturePush.timeout else { throw PromotedPushError.timedOut(fileName: push.fileName) }
                try await sleep(PromotedPicturePush.pollInterval)
                waited += PromotedPicturePush.pollInterval
            }
        }
    }

    /// Apple said no to the request itself, not to the key or the pace.
    private static func isRefusal(_ error: AppStoreConnectError) -> Bool {
        switch error {
        case .rejected: true
        case let .server(statusCode, _, _, _): (400..<500).contains(statusCode)
        default: false
        }
    }
}
