//
//  PendingChange+Price.swift
//  Atlas
//

import Foundation

// Which Pricing changes set a price, so Results and the price ladders
// apply: a subscription's `price.<product>.<territory>` and an in-app
// purchase's `iapPrice.<product>`. Offers, offer codes, price tests and
// new products live in the same section but set no price, and neither does
// cancelling a price that hasn't started.
extension PendingChange {
    var isPriceChange: Bool {
        guard section == .subscriptionPricing, !cancelsScheduledPrice else { return false }
        // "price.": without the dot, a price test's "pricetest." would count too.
        let subscription = PriceChangeFactory.changeID(productID: "", territoryID: "").dropLast()
        return id.hasPrefix(subscription) || id.hasPrefix(InAppPurchaseCountryPrices.idPrefix)
    }

    /// A price cut of at least `PendingChange.largeCut` percent, which
    /// Review & Push confirms like a price increase.
    var isLargePriceCut: Bool {
        guard isPriceChange, let deltaPercent else { return false }
        return deltaPercent <= -Self.largeCut
    }

    /// How far down a price has to go before Review & Push asks.
    static let largeCut = 30
}
