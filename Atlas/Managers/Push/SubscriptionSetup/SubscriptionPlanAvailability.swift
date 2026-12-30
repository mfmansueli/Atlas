//
//  SubscriptionPlanAvailability.swift
//  Atlas
//

import Foundation

/// Where one of a subscription's plans is sold, as App Store Connect answers
/// `GET /v1/subscriptions/{id}/planAvailabilities` (API 4.4), or the
/// deprecated `subscriptionAvailability`, which knows no plans.
struct SubscriptionPlanAvailability: Hashable, Sendable {
    var id: String
    var plan: SubscriptionPlanType
    var availableInNewTerritories: Bool?
    /// Read from the deprecated resource: its territories are there too.
    var isDeprecated = false

    static let type = "subscriptionPlanAvailabilities"
    static let path = "/v1/subscriptionPlanAvailabilities"

    /// `GET` its territories, IDs only.
    var territoriesPath: String {
        let resource = isDeprecated ? "/v1/subscriptionAvailabilities" : Self.path
        return "\(resource)/\(id)/availableTerritories?fields%5Bterritories%5D=currency&limit=200"
    }

    init(id: String, plan: SubscriptionPlanType) {
        self.id = id
        self.plan = plan
    }

    /// One plan of the list; a plan type Atlas doesn't know is left out.
    init?(plan resource: [String: Any]) {
        guard let id = resource["id"] as? String else { return nil }
        let attributes = resource["attributes"] as? [String: Any]
        guard let plan = (attributes?["planType"] as? String).map(SubscriptionPlanType.init(rawValue:)) ?? .upfront else { return nil }
        self.id = id
        self.plan = plan
        availableInNewTerritories = attributes?["availableInNewTerritories"] as? Bool
    }

    /// The deprecated resource: the subscription's one availability.
    init?(deprecated resource: [String: Any]) {
        guard let id = resource["id"] as? String else { return nil }
        self.id = id
        plan = .upfront
        availableInNewTerritories = (resource["attributes"] as? [String: Any])?["availableInNewTerritories"] as? Bool
        isDeprecated = true
    }
}
