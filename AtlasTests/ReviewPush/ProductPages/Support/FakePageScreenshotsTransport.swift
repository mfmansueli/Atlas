//
//  FakePageScreenshotsTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// Answers a custom product page's screenshot endpoints like App Store
/// Connect would and logs every call in order (`sets loc-en APP_IPHONE_67`,
/// `create set loc-en APP_IPHONE_67`, `reserve 1.png set-new`, `upload
/// shot-1 0`, `commit shot-1`, `status shot-1`, `delete old-1`, `reorder
/// set-new shot-1 shot-2`); a version localization's App Preview sets
/// and a page test version's too. It keeps the set as it goes, so a second push finds what the first
/// left. Nothing reaches the network.
final class FakePageScreenshotsTransport: PushTransport, ScreenshotUploadTransport {
    struct Script: Sendable {
        /// The localization's set of the device and its screenshots.
        var existing: (setID: String, screenshotIDs: [String])?
        /// What App Store Connect says of the existing ones, when it does.
        var facts: [MediaSetFile] = []
        /// Status checks answered before `COMPLETE`.
        var processingChecks = 0
        /// Apple's processing reports `FAILED`.
        var fails = false
        /// The uploads that lose the connection, until `reconnect`.
        var lostUploads: Set<String> = []
        /// The connection doesn't come back for the reservation either.
        var staysOffline = false
        /// Apple takes the commit and its answer never comes.
        var losesCommitAnswers = false
        /// How many the set takes: a reservation over it is refused.
        var limit: Int?
    }

    private struct State {
        var log: [String] = []
        var checks = 0
        var nextID = 1
        var uploaded: [String: Data] = [:]
        var commits: [String: String] = [:]
        var setID: String?
        var files: [MediaSetFile] = []
        var isConnected = false
    }

    private let script: Script
    private let state: Mutex<State>

    init(_ script: Script = Script()) {
        self.script = script
        var state = State()
        state.setID = script.existing?.setID
        state.files = (script.existing?.screenshotIDs ?? []).map { id in script.facts.first { $0.id == id } ?? MediaSetFile(id: id) }
        self.state = Mutex(state)
    }

    var log: [String] { state.withLock { $0.log } }

    /// What the set holds now, in order.
    var fileIDs: [String] { state.withLock { $0.files.map(\.id) } }

    func uploaded(_ id: String) -> Data? { state.withLock { $0.uploaded[id] } }

    /// The MD5 the commit of `id` sent.
    func checksum(_ id: String) -> String? { state.withLock { $0.commits[id] } }

    /// The connection is back: uploads go through, and the log starts over.
    func reconnect() {
        state.withLock { state in
            state.isConnected = true
            state.log = []
        }
    }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        let body = request.body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        let data = body?["data"] as? [String: Any]
        let attributes = data?["attributes"] as? [String: Any]
        let relationships = data?["relationships"] as? [String: Any]
        let parts = request.path.split(separator: "/").map(String.init)
        switch (request.method, parts.count > 1 ? parts[1] : "") {
        case (.post, "appScreenshotSets"), (.post, "appPreviewSets"):
            let localization = (relationships?["appCustomProductPageLocalization"] as? [String: Any]
                ?? relationships?["appStoreVersionLocalization"] as? [String: Any]
                ?? relationships?["appStoreVersionExperimentTreatmentLocalization"] as? [String: Any])?["data"] as? [String: Any]
            let kind = attributes?["screenshotDisplayType"] as? String ?? attributes?["previewType"] as? String ?? ""
            append("create \(parts[1]) \(localization?["id"] as? String ?? "") \(kind)".replacingOccurrences(of: "create appScreenshotSets", with: "create set"))
            state.withLock { $0.setID = "set-new" }
            return try response(["data": ["type": parts[1], "id": "set-new"]])
        case (.post, "appScreenshots"), (.post, "appPreviews"):
            return try reserve(attributes ?? [:], relationships: relationships ?? [:])
        case (.patch, "appScreenshots"), (.patch, "appPreviews"):
            return try commit(parts.last ?? "", checksum: attributes?["sourceFileChecksum"] as? String)
        case (.patch, "appScreenshotSets"), (.patch, "appPreviewSets"):
            let ids = (body?["data"] as? [[String: Any]] ?? []).compactMap { $0["id"] as? String }
            append((["reorder", parts[2]] + ids).joined(separator: " "))
            return AppStoreConnectResponse(data: Data(), rateLimit: nil)
        case (.delete, _):
            append("delete \(parts.last ?? "")")
            if script.staysOffline, !state.withLock({ $0.isConnected }) { throw URLError(.notConnectedToInternet) }
            state.withLock { state in state.files.removeAll { $0.id == parts.last } }
            return AppStoreConnectResponse(data: Data(), rateLimit: nil)
        default:
            append("unexpected \(request.method) \(request.path)")
            throw AppStoreConnectError.unexpectedPayload
        }
    }

    private func reserve(_ attributes: [String: Any], relationships: [String: Any]) throws -> AppStoreConnectResponse {
        let set = (relationships["appScreenshotSet"] as? [String: Any] ?? relationships["appPreviewSet"] as? [String: Any])?["data"] as? [String: Any]
        let mime = (attributes["mimeType"] as? String).map { " " + $0 } ?? ""
        let name = attributes["fileName"] as? String ?? ""
        let size = attributes["fileSize"] as? Int ?? 0
        let id = state.withLock { state -> String? in
            state.log.append("reserve \(name) \(set?["id"] as? String ?? "")\(mime)")
            if let limit = script.limit, state.files.count >= limit { return nil }
            defer { state.nextID += 1 }
            let id = "shot-\(state.nextID)"
            state.files.append(MediaSetFile(id: id, fileName: name, fileSize: size, state: "AWAITING_UPLOAD"))
            return id
        }
        guard let id else { throw AppStoreConnectError.rejected(statusCode: 409, code: "STATE_ERROR", detail: "The set is full.") }
        let operation: [String: Any] = ["method": "PUT", "url": "https://upload.example/\(id)/0", "offset": 0, "length": size, "requestHeaders": []]
        return try response(["data": ["type": "appScreenshots", "id": id, "attributes": ["uploadOperations": [operation]]]])
    }

    private func commit(_ id: String, checksum: String?) throws -> AppStoreConnectResponse {
        state.withLock { state in
            state.log.append("commit \(id)")
            state.commits[id] = checksum
            guard let index = state.files.firstIndex(where: { $0.id == id }) else { return }
            state.files[index].checksum = checksum
            state.files[index].state = "UPLOAD_COMPLETE"
        }
        if script.losesCommitAnswers { throw URLError(.timedOut) }
        return try response(["data": ["type": "appScreenshots", "id": id]])
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        let parts = path.split(separator: "?")[0].split(separator: "/").map(String.init)
        let owners = ["appCustomProductPageLocalizations", "appStoreVersionLocalizations", "appStoreVersionExperimentTreatmentLocalizations"]
        if parts.count == 4, owners.contains(parts[1]) {
            return try sets(path, parts: parts)
        }
        let id = parts.last ?? ""
        let checks = state.withLock { state -> Int in
            state.checks += 1
            state.log.append("status \(id)")
            return state.checks
        }
        var delivery: [String: Any] = ["state": script.fails ? "FAILED" : checks > script.processingChecks ? "COMPLETE" : "UPLOAD_COMPLETE"]
        if script.fails { delivery["errors"] = [["code": "IMAGE_TOOL_FAILURE", "description": "The image couldn’t be read."]] }
        let field = parts[1] == "appPreviews" ? "videoDeliveryState" : "assetDeliveryState"
        return try response(["data": ["type": parts[1], "id": id, "attributes": [field: delivery]]])
    }

    private func sets(_ path: String, parts: [String]) throws -> AppStoreConnectResponse {
        let query = URLComponents(string: "https://x\(path)")?.queryItems ?? []
        let isPreviews = parts[3] == "appPreviewSets"
        let kindField = isPreviews ? "previewType" : "screenshotDisplayType"
        let items = isPreviews ? "appPreviews" : "appScreenshots"
        let display = query.first { $0.name == "filter[\(kindField)]" }?.value ?? ""
        append("\(isPreviews ? "preview sets" : "sets") \(parts[2]) \(display)")
        let (setID, files) = state.withLock { ($0.setID, $0.files) }
        guard let setID else { return try response(["data": []]) }
        let included = files.map { file -> [String: Any] in
            var attributes: [String: Any] = ["fileName": file.fileName]
            attributes["fileSize"] = file.fileSize
            attributes["sourceFileChecksum"] = file.checksum
            if let state = file.state { attributes[isPreviews ? "videoDeliveryState" : "assetDeliveryState"] = ["state": state] }
            return ["type": items, "id": file.id, "attributes": attributes]
        }
        return try response([
            "data": [[
                "type": parts[3], "id": setID,
                "attributes": [kindField: display],
                "relationships": [items: ["data": files.map { ["type": items, "id": $0.id] }]],
            ]],
            "included": included,
        ])
    }

    func upload(_ operation: ScreenshotUploadOperation, data: Data, progress _: @escaping @Sendable (Int64) -> Void) async throws {
        let parts = operation.url.split(separator: "/")
        let id = String(parts[parts.count - 2])
        let isLost = state.withLock { state in
            state.log.append("upload \(id) \(parts.last ?? "")")
            if script.lostUploads.contains(id), !state.isConnected { return true }
            state.uploaded[id, default: Data()].append(operation.slice(of: data))
            return false
        }
        if isLost { throw URLError(.networkConnectionLost) }
    }

    private func append(_ line: String) {
        state.withLock { $0.log.append(line) }
    }

    private func response(_ object: [String: Any]) throws -> AppStoreConnectResponse {
        try AppStoreConnectResponse(data: JSONSerialization.data(withJSONObject: object), rateLimit: nil)
    }
}
