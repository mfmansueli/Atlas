//
//  ScheduledPriceError.swift
//  Atlas
//

import Foundation

/// Why a price scheduled for later couldn't be taken away or replaced, in
/// Atlas's words.
enum ScheduledPriceError: LocalizedError, Hashable, Sendable {
    /// Its day came while the change waited, and a price in effect stays.
    case hasStarted(ScheduledSubscriptionPrice)
    /// It was deleted to make room for a new price, Apple refused the new
    /// one, and then the old one too.
    case notPutBack(ScheduledSubscriptionPrice, refusal: String)

    var errorDescription: String? {
        switch self {
        case let .hasStarted(price):
            String(
                localized: "The price for \(Self.day(price)) has started in \(Self.place(price)), so it stays. Set another one in Pricing.",
                comment: "kind:error"
            )
        case let .notPutBack(price, refusal):
            AppleErrorCopy(
                summary: String(
                    localized: "\(Self.place(price)) lost its price for \(Self.day(price)): Apple refused the new one. Try again, or set it in Pricing.",
                    comment: "kind:error"
                ),
                details: refusal
            ).text
        }
    }

    private static func place(_ price: ScheduledSubscriptionPrice) -> String {
        TerritoryCatalog.standard.territory(alpha3: price.territoryID)?.name ?? price.territoryID
    }

    private static func day(_ price: ScheduledSubscriptionPrice) -> String {
        AnalyticsDay(iso: price.startDay).map { PricingText.date($0.date) } ?? price.startDay
    }
}
