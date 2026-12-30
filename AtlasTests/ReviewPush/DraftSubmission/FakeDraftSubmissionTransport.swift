//
//  FakeDraftSubmissionTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// App Store Connect with one draft submission: `items` are in it until
/// they're deleted, and `versions` are the versions of what they're of, by
/// the owner's ID. A version's localization answers with its version.
final class FakeDraftSubmissionTransport: PushTransport {
    private struct State {
        var items: [DraftSubmissionItem]
        var fetched: [String] = []
        var deleted: [String] = []
    }

    private let state: Mutex<State>
    private let versions: [String: [String]]
    private let deleteFailure: AppStoreConnectError?
    private let readFailure: AppStoreConnectError?
    /// Owners whose versions can't be read.
    private let unreadable: Set<String>

    init(
        items: [DraftSubmissionItem], versions: [String: [String]] = [:], deleteFailure: AppStoreConnectError? = nil,
        readFailure: AppStoreConnectError? = nil, unreadable: Set<String> = []
    ) {
        self.unreadable = unreadable
        state = Mutex(State(items: items))
        self.versions = versions
        self.deleteFailure = deleteFailure
        self.readFailure = readFailure
    }

    var fetched: [String] { state.withLock { $0.fetched } }
    var deleted: [String] { state.withLock { $0.deleted } }

    /// Someone took it out, or added it, in App Store Connect.
    func setItems(_ items: [DraftSubmissionItem]) {
        state.withLock { $0.items = items }
    }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        if let deleteFailure { throw deleteFailure }
        state.withLock { state in
            state.deleted.append(request.path)
            state.items.removeAll { request.path == "/v1/reviewSubmissionItems/\($0.id)" }
        }
        return AppStoreConnectResponse(data: Data(), rateLimit: nil)
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        state.withLock { $0.fetched.append(path) }
        if let readFailure { throw readFailure }
        let items = state.withLock { $0.items }
        if path.contains("/reviewSubmissions?") {
            return try Self.answer(items.isEmpty ? [] : [["type": "reviewSubmissions", "id": "draft"]])
        }
        if path.hasPrefix("/v1/reviewSubmissions/draft/items") {
            return try Self.answer(items.map { item in
                ["type": "reviewSubmissionItems", "id": item.id, "relationships": [
                    item.relationship: ["data": ["type": "any", "id": item.resourceID]], "gameCenterAchievementVersion": ["links": [String: String]()],
                ]]
            })
        }
        let owner = path.split(separator: "?")[0].split(separator: "/").map(String.init)
        if !unreadable.isDisjoint(with: owner) { throw AppStoreConnectError.server(statusCode: 500, detail: "Down") }
        if path.hasPrefix("/v1/appStoreVersionLocalizations/") {
            let version = versions[owner.last ?? ""]?.first ?? ""
            return try Self.answer(["type": "appStoreVersionLocalizations", "id": owner.last ?? "", "relationships": [
                "appStoreVersion": ["data": ["type": "appStoreVersions", "id": version]],
            ]])
        }
        return try Self.answer((versions[owner.dropLast().last ?? ""] ?? []).map { ["type": "any", "id": $0] })
    }

    private static func answer(_ data: Any) throws -> AppStoreConnectResponse {
        try AppStoreConnectResponse(data: JSONSerialization.data(withJSONObject: ["data": data]), rateLimit: nil)
    }
}
