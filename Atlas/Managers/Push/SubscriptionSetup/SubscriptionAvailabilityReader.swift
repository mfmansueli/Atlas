//
//  SubscriptionAvailabilityReader.swift
//  Atlas
//

import Foundation

/// Reads where a subscription is sold, plan by plan. App Store Connect's
/// deprecated `subscriptionAvailability` answers for a subscription whose
/// plans it doesn't list.
struct SubscriptionAvailabilityReader: Hashable, Sendable {
    var subscriptionID: String

    /// `GET` the subscription's plans.
    var plansPath: String {
        "/v1/subscriptions/\(subscriptionID)/planAvailabilities"
            + "?fields%5BsubscriptionPlanAvailabilities%5D=availableInNewTerritories,planType&limit=200"
    }

    /// `GET` its availability from before the plans (deprecated in 4.4).
    var deprecatedPath: String {
        "/v1/subscriptions/\(subscriptionID)/subscriptionAvailability?fields%5BsubscriptionAvailabilities%5D=availableInNewTerritories"
    }

    /// The plans it's sold with; the plan paid at once, from the deprecated
    /// resource, when the list doesn't have it. Empty when it's sold nowhere.
    @MainActor
    func plans(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void) async throws -> [SubscriptionPlanAvailability] {
        var plans: [SubscriptionPlanAvailability] = []
        do {
            plans = try await PushPagedRead.resources(at: plansPath, via: transport, note: note).data
                .compactMap(SubscriptionPlanAvailability.init(plan:))
        } catch AppStoreConnectError.notFound {}
        guard !plans.contains(where: { $0.plan == .upfront }) else { return plans }
        do {
            let response = try await transport.fetch(deprecatedPath)
            note(response.rateLimit)
            let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
            if let upfront = (object?["data"] as? [String: Any]).flatMap(SubscriptionPlanAvailability.init(deprecated:)) { plans.append(upfront) }
        } catch AppStoreConnectError.notFound {}
        return plans
    }

    /// The countries and regions the plan paid at once is sold in, which
    /// Atlas's prices and offers are for; empty when there are none.
    @MainActor
    func territoryIDs(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void) async throws -> [String] {
        guard let upfront = try await plans(via: transport, note: note).first(where: { $0.plan == .upfront }) else { return [] }
        return try await PushPagedRead.resources(at: upfront.territoriesPath, via: transport, note: note).data.compactMap { $0["id"] as? String }
    }
}
