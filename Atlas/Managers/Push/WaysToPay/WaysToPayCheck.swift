//
//  WaysToPayCheck.swift
//  Atlas
//

import Foundation

/// Reads a subscription's prices once before a change to how people pay it,
/// so a price somebody set in App Store Connect meanwhile isn't written
/// over. One read stands for every country the change is about.
struct WaysToPayCheck: Hashable, Sendable {
    var subscriptionID: String
    var plan: SubscriptionPlanType
    private var creates: [SubscriptionPriceCreateRequest]
    private var availability: MonthlyPlanAvailability?

    /// Nil for any other change, and for one that puts old values back.
    init?(_ change: PendingChange) {
        guard change.waysToPay != nil else { return nil }
        creates = change.requests.compactMap(SubscriptionPriceCreateRequest.init).filter { $0.atlas?.current != nil }
        availability = change.requests.lazy.compactMap(MonthlyPlanAvailability.init).first { $0.was != nil && $0.availabilityID != nil }
        guard let id = creates.first?.subscriptionID ?? availability?.subscriptionID else { return nil }
        subscriptionID = id
        plan = creates.first?.plan ?? .monthly
    }

    /// `GET` every price of the way to pay, IDs and days alone.
    static func path(subscriptionID: String, plan: SubscriptionPlanType) -> String {
        "/v1/subscriptions/\(subscriptionID)/prices?filter%5BplanType%5D=\(plan.rawValue)&include=territory"
            + "&fields%5BsubscriptionPrices%5D=startDate,preserved,planType,territory&fields%5Bterritories%5D=currency&limit=200"
    }

    /// Throws `WaysToPayStop` when something changed. `putBack` has the
    /// scheduled prices an earlier try deleted and made again.
    @MainActor
    func run(
        putBack: [String: String], today: Date, via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void
    ) async throws {
        if let availability, let id = availability.availabilityID, let was = availability.was {
            let plan = SubscriptionPlanAvailability(id: id, plan: .monthly)
            let now = try await PushPagedRead.resources(at: plan.territoriesPath, via: transport, note: note).data.compactMap { $0["id"] as? String }
            guard Set(now) == Set(was) else { throw WaysToPayStop.countriesChanged }
        }
        guard !creates.isEmpty else { return }
        let document: PricingAPIDocument<SubscriptionPriceAttributes> = try await PushPagedRead.document(
            at: Self.path(subscriptionID: subscriptionID, plan: plan), via: transport, note: note
        )
        let changed = changedTerritoryIDs(in: document.data, putBack: putBack, today: AnalyticsDay(today).iso)
        guard changed.isEmpty else { throw WaysToPayStop.pricesChanged(territoryIDs: changed) }
    }

    /// Countries whose price in effect is another one, or that have a later
    /// price the change doesn't know. A later price that's gone is fine:
    /// then there's nothing to make room for.
    func changedTerritoryIDs(in prices: [SubscriptionPriceReading.Price], putBack: [String: String], today: String) -> [String] {
        let current = SubscriptionPriceReading.current(prices, plan: plan, today: today)
        let scheduled = SubscriptionPriceReading.scheduled(prices, plan: plan, today: today)
        return creates.filter { create in
            guard current[create.territoryID]?.id == create.atlas?.current else { return true }
            guard let next = scheduled[create.territoryID]?.id else { return false }
            return next != create.atlas?.replaces?.id && next != putBack[create.territoryID]
        }.map(\.territoryID)
    }
}
