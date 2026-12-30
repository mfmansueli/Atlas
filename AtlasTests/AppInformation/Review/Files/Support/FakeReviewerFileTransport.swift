//
//  FakeReviewerFileTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// Answers a file for the reviewer's endpoints like App Store Connect would,
/// logging every call in order (`contact v14`, `list review-1`, `delete
/// old`, `reserve demo.mp4 1000 review-1`, `upload up1 0`, `commit up1
/// <md5> true`, `status up1`). Nothing reaches the network.
final class FakeReviewerFileTransport: PushTransport, ScreenshotUploadTransport {
    struct Script: Sendable {
        /// The version has App Review details.
        var hasContact = true
        /// The files the version has: (id, name, size, MD5, state).
        var files: [File] = []
        /// Status checks answered `UPLOAD_COMPLETE` before `COMPLETE`.
        var processingChecks = 1
        /// Apple's processing reports `FAILED`.
        var fails = false
    }

    struct File: Sendable {
        var id: String
        var name = "demo.mp4"
        var size = 1000
        var checksum: String?
        var state = "COMPLETE"

        var json: String {
            let md5 = checksum.map { "\"\($0)\"" } ?? "null"
            return #"""
            {"type":"appStoreReviewAttachments","id":"\#(id)","attributes":{"fileName":"\#(name)","fileSize":\#(size),\#
            "sourceFileChecksum":\#(md5),"assetDeliveryState":{"state":"\#(state)"}}}
            """#
        }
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

    private static func response(_ json: String = "{}") -> AppStoreConnectResponse {
        AppStoreConnectResponse(data: Data(json.utf8), rateLimit: nil)
    }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        let body = request.body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        let data = body?["data"] as? [String: Any]
        let attributes = data?["attributes"] as? [String: Any]
        let id = request.path.split(separator: "/").last.map(String.init) ?? ""
        switch request.method {
        case .post:
            let size = attributes?["fileSize"] as? Int ?? 0
            let owner = data.flatMap { PushPagedRead.relationshipID("appStoreReviewDetail", of: $0) } ?? ""
            append("reserve \(attributes?["fileName"] as? String ?? "") \(size) \(owner)")
            let half = size / 2
            return Self.response(#"""
            {"data":{"type":"appStoreReviewAttachments","id":"up1","attributes":{"uploadOperations":[\#
            {"method":"PUT","url":"https://upload.example/up1/0","offset":0,"length":\#(half),"requestHeaders":[]},\#
            {"method":"PUT","url":"https://upload.example/up1/1","offset":\#(half),"length":\#(size - half),"requestHeaders":[]}]}}}
            """#)
        case .patch:
            append("commit \(id) \(attributes?["sourceFileChecksum"] as? String ?? "") \(attributes?["uploaded"] as? Bool ?? false)")
        case .delete:
            append("delete \(id)")
        }
        return Self.response()
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        let parts = path.split(separator: "?")[0].split(separator: "/").map(String.init)
        if parts.last == "appStoreReviewDetail" {
            append("contact \(parts[2])")
            guard script.hasContact else { throw AppStoreConnectError.notFound(detail: nil) }
            return Self.response(#"{"data":{"type":"appStoreReviewDetails","id":"review-1"}}"#)
        }
        if parts.last == "appStoreReviewAttachments" {
            append("list \(parts[2])")
            return Self.response(#"{"data":[\#(script.files.map(\.json).joined(separator: ","))]}"#)
        }
        let id = parts.last ?? ""
        append("status \(id)")
        let checks = state.withLock { state -> Int in
            state.checks += 1
            return state.checks
        }
        let delivery = script.fails ? "FAILED" : (checks > script.processingChecks ? "COMPLETE" : "UPLOAD_COMPLETE")
        let errors = script.fails ? #","errors":[{"code":"FILE_INVALID","description":"The file couldn't be read."}]"# : ""
        return Self.response(#"{"data":{"id":"\#(id)","attributes":{"assetDeliveryState":{"state":"\#(delivery)"\#(errors)}}}}"#)
    }

    func upload(_ operation: ScreenshotUploadOperation, data: Data, progress _: @escaping @Sendable (Int64) -> Void) async throws {
        let part = operation.url.split(separator: "/").suffix(2).joined(separator: " ")
        state.withLock {
            $0.log.append("upload \(part)")
            $0.uploaded.append(operation.slice(of: data))
        }
    }
}
