//
//  SubscriptionLevelWrite.swift
//  Atlas
//

import Foundation

/// One plan's new level in its group: `PATCH /v1/subscriptions/{id}`
/// `{groupLevel}` (OpenAPI 4.6.1, `SubscriptionUpdateRequest`). Apple's
/// documentation doesn't say what a move does to the group's other plans,
/// so nothing is assumed: the change's first step reads every plan it
/// moves before any of them goes, and stops when App Store Connect has
/// another level than the person saw. What only the push reads is in the
/// body's `atlas`, which Apple never gets (`asSent`).
struct SubscriptionLevelWrite: Hashable, Sendable {
    /// A plan's move: the level App Store Connect had, and the new one.
    struct Move: Hashable, Codable, Sendable {
        /// The subscription's ID in App Store Connect.
        var id: String
        var name: String
        var old: Int?
        var new: Int
    }

    var subscriptionID: String
    var level: Int
    var name: String
    /// Every move of the change, on its first step only.
    var checks: [Move]

    static let type = "subscriptions"
    private static let metaKey = "atlas"

    /// The step a queued change carries; nil for any other request.
    init?(_ request: PushRequest) {
        let parts = request.path.split(separator: "/")
        guard request.method == .patch, parts.count == 3, parts[0] == "v1", parts[1] == Self.type,
              let body = PushPagedRead.body(of: request),
              let level = ((body["data"] as? [String: Any])?["attributes"] as? [String: Any])?["groupLevel"] as? Int
        else { return nil }
        subscriptionID = String(parts[2])
        self.level = level
        let meta = body[Self.metaKey] as? [String: Any]
        name = meta?["name"] as? String ?? subscriptionID
        let checks = (meta?["checks"]).flatMap { try? JSONSerialization.data(withJSONObject: $0) }
        self.checks = checks.flatMap { try? JSONDecoder().decode([Move].self, from: $0) } ?? []
    }

    private init(_ move: Move, checks: [Move]) {
        subscriptionID = move.id
        level = move.new
        name = move.name
        self.checks = checks
    }

    /// The queued requests of a change: one per plan, the first with what
    /// has to be so before any goes.
    static func requests(for moves: [Move]) -> [PushRequest] {
        moves.enumerated().map { index, move in Self(move, checks: index == 0 ? moves : []).request }
    }

    private var path: String { "/v1/\(Self.type)/\(subscriptionID)" }

    /// The queued request.
    var request: PushRequest {
        var body = document
        var meta: [String: Any] = ["name": name]
        if !checks.isEmpty, let data = try? JSONEncoder().encode(checks), let list = try? JSONSerialization.jsonObject(with: data) {
            meta["checks"] = list
        }
        body[Self.metaKey] = meta
        return PushPagedRead.request(.patch, path, body)
    }

    /// The `PATCH` as Apple gets it.
    var asSent: PushRequest {
        PushPagedRead.request(.patch, path, document)
    }

    private var document: [String: Any] {
        ["data": ["type": Self.type, "id": subscriptionID, "attributes": ["groupLevel": level]]]
    }

    // MARK: - Sending

    /// `GET` a plan's level now.
    static func levelPath(_ subscriptionID: String) -> String {
        "/v1/\(type)/\(subscriptionID)?fields%5B\(type)%5D=groupLevel"
    }

    /// Checks every plan of the change first (its first step), then sends
    /// this plan's level. `note` gets each response's rate limit.
    @MainActor
    func send(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void) async throws {
        for move in checks {
            let response = try await transport.fetch(Self.levelPath(move.id))
            note(response.rateLimit)
            let now = Self.level(in: response.data)
            // Already there: an earlier try of this push.
            guard now == move.old || now == move.new else { throw SubscriptionLevelStop.movedMeanwhile(plan: move.name, level: now) }
        }
        do {
            try await note(transport.send(asSent).rateLimit)
        } catch let refusal as AppStoreConnectError where refusal.isUnmodifiable {
            throw SubscriptionLevelStop.withAppReview(plan: name, refusal: refusal.pushFailureText)
        }
    }

    private static func level(in data: Data) -> Int? {
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        return ((object?["data"] as? [String: Any])?["attributes"] as? [String: Any])?["groupLevel"] as? Int
    }
}
