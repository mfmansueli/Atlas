//
//  FakeEncryptionDocumentTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// Answers an encryption document's endpoints like App Store Connect
/// would, logging every call in order (`current decl-1`, `reserve
/// ccats.pdf 1000 decl-1`, `upload up1 0`, `commit up1 <md5> true`,
/// `status up1`). Nothing reaches the network.
final class FakeEncryptionDocumentTransport: PushTransport, ScreenshotUploadTransport {
    struct Script: Sendable {
        /// The document the declaration has: (name, size, MD5, state).
        var current: Document?
        /// What the status reads until the last one.
        var states = ["UPLOAD_COMPLETE", "COMPLETE"]
    }

    struct Document: Sendable {
        var name = "ccats.pdf"
        var size = 1000
        var checksum: String?
        var state = "COMPLETE"
    }

    private let script: Script
    private let state = Mutex<(log: [String], uploaded: Data, checks: Int)>(([], Data(), 0))

    init(_ script: Script = Script()) {
        self.script = script
    }

    var log: [String] { state.withLock { $0.log } }
    var uploaded: Data { state.withLock { $0.uploaded } }

    private func append(_ line: String) {
        state.withLock { $0.log.append(line) }
    }

    private static func response(id: String, attributes: [String: Any]) throws -> AppStoreConnectResponse {
        let object: [String: Any] = ["data": ["type": "appEncryptionDeclarationDocuments", "id": id, "attributes": attributes]]
        return try AppStoreConnectResponse(data: JSONSerialization.data(withJSONObject: object), rateLimit: nil)
    }

    /// Two parts.
    private static func operations(_ id: String, size: Int) -> [[String: Any]] {
        let half = size / 2
        return [(0, half), (half, size - half)].enumerated().map { index, part in
            ["method": "PUT", "url": "https://upload.example/\(id)/\(index)", "offset": part.0, "length": part.1, "requestHeaders": []]
        }
    }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        let data = PushPagedRead.body(of: request)?["data"] as? [String: Any]
        let attributes = data?["attributes"] as? [String: Any]
        let id = request.path.split(separator: "/").last.map(String.init) ?? ""
        switch (request.method, request.path) {
        case (.post, "/v1/appEncryptionDeclarationDocuments"):
            let size = attributes?["fileSize"] as? Int ?? 0
            let owner = data.flatMap { PushPagedRead.relationshipID("appEncryptionDeclaration", of: $0) } ?? ""
            append("reserve \(attributes?["fileName"] as? String ?? "") \(size) \(owner)")
            return try Self.response(id: "up1", attributes: ["uploadOperations": Self.operations("up1", size: size)])
        case (.post, _):
            append("create \(id)")
            return AppStoreConnectResponse(data: Data(#"{"data":{"type":"appEncryptionDeclarations","id":"decl-new"}}"#.utf8), rateLimit: nil)
        case let (.patch, path) where path.hasPrefix(EncryptionDocumentPush.collectionPath):
            append("commit \(id) \(attributes?["sourceFileChecksum"] as? String ?? "") \(attributes?["uploaded"] as? Bool ?? false)")
        default:
            append("\(request.method.rawValue) \(id)")
        }
        return AppStoreConnectResponse(data: Data("{}".utf8), rateLimit: nil)
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        let parts = path.split(separator: "?")[0].split(separator: "/").map(String.init)
        if parts.last == "appEncryptionDeclarationDocument" {
            append("current \(parts[2])")
            guard let current = script.current else { throw AppStoreConnectError.notFound(detail: nil) }
            var attributes: [String: Any] = [
                "fileName": current.name, "fileSize": current.size, "assetDeliveryState": ["state": current.state],
                "uploadOperations": Self.operations("old", size: current.size),
            ]
            attributes["sourceFileChecksum"] = current.checksum
            return try Self.response(id: "old", attributes: attributes)
        }
        let id = parts.last ?? ""
        append("status \(id)")
        let index = state.withLock { state -> Int in
            defer { state.checks += 1 }
            return min(state.checks, script.states.count - 1)
        }
        return try Self.response(id: id, attributes: ["assetDeliveryState": ["state": script.states[index]]])
    }

    func upload(_ operation: ScreenshotUploadOperation, data: Data, progress _: @escaping @Sendable (Int64) -> Void) async throws {
        let part = operation.url.split(separator: "/").suffix(2).joined(separator: " ")
        state.withLock {
            $0.log.append("upload \(part)")
            $0.uploaded.append(operation.slice(of: data))
        }
    }
}
