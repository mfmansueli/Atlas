//
//  PendingChange+OfferResults.swift
//  Atlas
//

import Foundation

// Which Pricing changes Results reads trials and offers for (board 101): a
// subscription's introductory offer (`introductoryOffer.<app>.<product>`,
// created, replaced, ended or deleted), its promotional and win-back offers
// and its offer codes. An in-app purchase's offer codes aren't: Sales and
// Trends' subscription reports don't count in-app purchases.
extension PendingChange {
    static let measuredOfferPrefixes = ["introductoryOffer.", "promotionalOffer.", "winBackOffer.", "offerCode."]

    var isMeasuredOffer: Bool {
        section == .subscriptionPricing && Self.measuredOfferPrefixes.contains { id.hasPrefix($0) }
    }

    /// Whether Results has something to read for it: a price, or an offer
    /// measured above.
    var hasResults: Bool { isPriceChange || isMeasuredOffer }
}
