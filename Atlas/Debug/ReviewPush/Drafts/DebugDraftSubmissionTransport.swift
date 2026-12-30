//
//  DebugDraftSubmissionTransport.swift
//  Atlas
//

#if DEBUG
import Foundation
import Synchronization

/// App Store Connect with a draft submission nobody sent: `items` are in it
/// until one is deleted, unless `refusal` says it can't be. Everything else
/// goes as in `DebugPushTransport`.
final class DebugDraftSubmissionTransport: PushTransport {
    private let base = DebugPushTransport(delay: .milliseconds(150))
    private let items: Mutex<[DraftSubmissionItem]>
    /// The version of a page or a product, by the end of its path.
    private let versions: [String: String]
    private let refusal: AppStoreConnectError?

    init(items: [DraftSubmissionItem], versions: [String: String], refusal: AppStoreConnectError? = nil) {
        self.items = Mutex(items)
        self.versions = versions
        self.refusal = refusal
    }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        if request.method == .delete, request.path.hasPrefix("/v1/reviewSubmissionItems/") {
            try await Task.sleep(for: .milliseconds(600))
            if let refusal { throw refusal }
            items.withLock { items in items.removeAll { request.path.hasSuffix("/\($0.id)") } }
        }
        return try await base.send(request)
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        if path.contains("/reviewSubmissions?") { return Self.list([["type": "reviewSubmissions", "id": "draft"]]) }
        if path.hasPrefix("/v1/reviewSubmissions/draft/items") {
            return Self.list(items.withLock { $0 }.map { item in
                ["type": "reviewSubmissionItems", "id": item.id, "relationships": [item.relationship: ["data": ["type": "", "id": item.resourceID]]]]
            })
        }
        if path.contains("ersions?") {
            let version = versions.first { path.contains("/\($0.key)/") }?.value
            return Self.list(version.map { [["type": "", "id": $0]] } ?? [])
        }
        return try await base.fetch(path)
    }

    private static func list(_ data: [[String: Any]]) -> AppStoreConnectResponse {
        AppStoreConnectResponse(data: (try? JSONSerialization.data(withJSONObject: ["data": data])) ?? Data())
    }
}
#endif
