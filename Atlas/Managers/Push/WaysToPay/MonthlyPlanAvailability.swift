//
//  MonthlyPlanAvailability.swift
//  Atlas
//

import Foundation

/// Where a subscription can be paid monthly for 12 months, as a queued
/// change writes it. Apple wants it before a monthly price, has no way to
/// delete it, and takes the countries whole: none left is how it stops.
struct MonthlyPlanAvailability: Codable, Hashable, Sendable {
    var subscriptionID: String
    /// The resource, when it was there as the change was made.
    var availabilityID: String?
    /// Every country it's offered in from now on.
    var territoryIDs: [String]
    /// Everywhere Apple allows, so countries Apple adds later too.
    var isEverywhere: Bool
    /// The countries it was offered in when the change was made; nil in an
    /// undo, which doesn't ask.
    var was: [String]?

    static let path = SubscriptionPlanAvailability.path

    init(subscriptionID: String, availabilityID: String?, territoryIDs: some Sequence<String>, isEverywhere: Bool, was: (some Sequence<String>)?) {
        self.subscriptionID = subscriptionID
        self.availabilityID = availabilityID
        self.territoryIDs = territoryIDs.sorted()
        self.isEverywhere = isEverywhere
        self.was = was?.sorted()
    }

    /// The step a queued change carries; nil for any other request.
    init?(_ request: PushRequest) {
        guard request.method == .post, request.path == Self.path, let body = request.body,
              let decoded = try? JSONDecoder().decode(Self.self, from: body)
        else { return nil }
        self = decoded
    }

    /// The queued request, with what only the push reads.
    var request: PushRequest {
        (try? PushRequest.json(.post, Self.path, self)) ?? PushRequest(method: .post, path: Self.path)
    }

    /// `POST` for a subscription that never had it.
    var creation: PushRequest {
        PushPagedRead.request(.post, Self.path, [
            "data": [
                "type": SubscriptionPlanAvailability.type,
                "attributes": ["availableInNewTerritories": isEverywhere, "planType": SubscriptionPlanType.monthly.rawValue],
                "relationships": [
                    "subscription": ["data": ["type": "subscriptions", "id": subscriptionID]],
                    "availableTerritories": ["data": territories],
                ],
            ],
        ])
    }

    /// `PATCH` for one that's there.
    func update(_ id: String) -> PushRequest {
        PushPagedRead.request(.patch, "\(Self.path)/\(id)", [
            "data": [
                "type": SubscriptionPlanAvailability.type,
                "id": id,
                "attributes": ["availableInNewTerritories": isEverywhere],
                "relationships": ["availableTerritories": ["data": territories]],
            ],
        ])
    }

    private var territories: [[String: String]] {
        territoryIDs.map { ["type": "territories", "id": $0] }
    }

    /// Makes it so. One App Store Connect has already (an earlier try it
    /// answered too late) is updated instead of made twice.
    @MainActor
    func send(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void) async throws {
        if let availabilityID {
            try await note(transport.send(update(availabilityID)).rateLimit)
            return
        }
        guard !territoryIDs.isEmpty else {
            guard let id = try await existingID(via: transport, note: note) else { return }
            try await note(transport.send(update(id)).rateLimit)
            return
        }
        do {
            try await note(transport.send(creation).rateLimit)
        } catch let refusal as AppStoreConnectError where refusal.isRefusal {
            guard let id = try? await existingID(via: transport, note: note) else { throw refusal }
            try await note(transport.send(update(id)).rateLimit)
        }
    }

    @MainActor
    private func existingID(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void) async throws -> String? {
        try await SubscriptionAvailabilityReader(subscriptionID: subscriptionID).plans(via: transport, note: note)
            .first { $0.plan == .monthly && !$0.isDeprecated }?.id
    }
}
