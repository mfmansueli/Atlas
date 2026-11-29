//
//  PriorPriceChange.swift
//  Atlas
//

import Foundation

/// An earlier price change in a territory and the starts 28 days either side.
/// Its presence makes a suggestion High confidence.
struct PriorPriceChange: Hashable, Sendable {
    var date: Date
    /// The price before the change; the current price is the one after.
    var previousPrice: Decimal
    var before: SalesSignal
    var after: SalesSignal
    /// The price it changed to; nil when only the price before was kept
    /// (the current price then is the one after).
    var newPrice: Decimal?

    /// Whether the change brought more starts for the people who came:
    /// starts per download (per page view without downloads) on each side,
    /// so a busier month after isn't read as a lift. Raw starts only when a
    /// side has no visitors to count them against.
    var liftedStarts: Bool {
        if let rateBefore = before.conversion, let rateAfter = after.conversion, before.countsDownloads == after.countsDownloads {
            return rateAfter > rateBefore
        }
        return after.starts > before.starts
    }

    /// Whether the change lowered the price; `current` stands in for the
    /// price after when it wasn't kept.
    func wasCut(current: Decimal) -> Bool {
        (newPrice ?? current) < previousPrice
    }

    /// A cut that didn't lift starts: the price holds where it is. A raise
    /// is judged by its result in Results, not by whether starts rose.
    func cutDidntLift(current: Decimal) -> Bool {
        wasCut(current: current) && !liftedStarts
    }
}
