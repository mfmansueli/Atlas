//
//  WaysToPayPrice.swift
//  Atlas
//

import Foundation

/// A price App Store Connect has for one country: in effect, or for a later
/// day, with the steps for groups that are part of it.
struct WaysToPayPrice: Hashable, Sendable {
    /// The `subscriptionPrices` resource.
    var id: String
    var price: Decimal
    var pricePointID: String
    /// "2027-01-15"; nil since the beginning.
    var startDay: String?
    /// Fewest seats first; empty when every seat costs the same.
    var steps: [GroupPriceStep] = []

    /// What a push needs to delete it, or to make it again.
    func resource(subscriptionID: String, territoryID: String, plan: SubscriptionPlanType) -> ScheduledSubscriptionPrice {
        ScheduledSubscriptionPrice(
            id: id, subscriptionID: subscriptionID, territoryID: territoryID, pricePointID: pricePointID, startDay: startDay ?? "",
            plan: plan, steps: steps
        )
    }
}
