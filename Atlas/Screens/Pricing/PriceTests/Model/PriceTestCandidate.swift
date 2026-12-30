//
//  PriceTestCandidate.swift
//  Atlas
//

import Foundation

/// One country a price test could move: today's price, Apple's price
/// points there (for rounding), the suggested purchasing-power price, and
/// its last 28 days.
struct PriceTestCandidate: Sendable {
    /// Why a test can't move its price.
    enum Hold: Sendable {
        /// Groups have their own prices there; a test price would drop them.
        case groupPrices
        /// Apple keeps one scheduled price per country, and it's taken.
        case scheduledPrice
        /// A price change for it waits in Review & Push.
        case queuedPrice
    }

    var territory: Territory
    var current: PricePoint
    var ladder: PricePointLadder?
    /// The suggestion's price; nil when the country has none.
    var suggested: PricePoint?
    var recent: SalesSignal?
    var hold: Hold?
}
