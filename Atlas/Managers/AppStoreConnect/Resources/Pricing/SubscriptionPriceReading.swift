//
//  SubscriptionPriceReading.swift
//  Atlas
//

import Foundation

/// Which of a subscription's prices is which. App Store Connect lists them
/// all together: the ones that ended, the one in effect, one that starts
/// later, those it preserves for earlier subscribers, and the same again for
/// a year paid monthly. Pricing and the check before a push read them the
/// same way, through here. Days are text, "2026-12-29", which sorts.
enum SubscriptionPriceReading {
    typealias Price = PricingAPIResource<SubscriptionPriceAttributes>

    /// Each territory's price in effect on `today`: the latest that has
    /// started (no start day means since the beginning). Of two from the
    /// same day, the one that isn't kept for earlier subscribers.
    static func current(_ prices: [Price], plan: SubscriptionPlanType = .upfront, today: String) -> [String: Price] {
        var best: [String: Price] = [:]
        for price in prices where price.attributes.plan == plan && start(price) <= today {
            guard let territoryID = price.related("territory")?.id else { continue }
            if let existing = best[territoryID], !isNewer(price, than: existing) { continue }
            best[territoryID] = price
        }
        return best
    }

    /// Each territory's price that starts after `today`. Apple keeps one per
    /// territory; were there more, the first to start.
    static func scheduled(_ prices: [Price], plan: SubscriptionPlanType = .upfront, today: String) -> [String: Price] {
        var next: [String: Price] = [:]
        for price in prices where price.attributes.plan == plan && start(price) > today {
            guard let territoryID = price.related("territory")?.id else { continue }
            if let existing = next[territoryID], start(existing) <= start(price) { continue }
            next[territoryID] = price
        }
        return next
    }

    /// Territories whose price in effect or scheduled one has steps for groups.
    static func groupPriceTerritoryIDs(_ prices: [Price], today: String) -> Set<String> {
        let live = [current(prices, today: today), scheduled(prices, today: today)]
        return Set(live.flatMap { $0.filter { !$0.value.relatedAll("additionalPriceTiers").isEmpty }.keys })
    }

    private static func start(_ price: Price) -> String {
        price.attributes.startDate ?? ""
    }

    private static func isNewer(_ price: Price, than other: Price) -> Bool {
        if start(price) != start(other) { return start(price) > start(other) }
        return other.attributes.preserved == true && price.attributes.preserved != true
    }
}
