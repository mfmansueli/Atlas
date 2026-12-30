//
//  SubscriptionPriceStop.swift
//  Atlas
//

import Foundation

/// What the read before a price change finds that stops it: the change would
/// break something in App Store Connect the person can't see from its row.
enum SubscriptionPriceStop: LocalizedError, Hashable, Sendable {
    /// The territory has group prices, and a price without the steps it has
    /// now would take them away.
    case groupPrices(territoryID: String)
    /// Another price was scheduled there since Pricing read the prices.
    case scheduledMeanwhile(territoryID: String, day: String)

    var errorDescription: String? {
        switch self {
        case let .groupPrices(territoryID):
            Self.groupPricesText(TerritoryCatalog.standard.territory(alpha3: territoryID)?.name ?? territoryID)
        case let .scheduledMeanwhile(territoryID, day):
            String(
                localized: "\(TerritoryCatalog.standard.territory(alpha3: territoryID)?.name ?? territoryID) already has a price for \(AnalyticsDay(iso: day).map { PricingText.date($0.date) } ?? day). Refresh Pricing, then set the price again.",
                comment: "kind:error"
            )
        }
    }

    /// "Japan has group prices, and this price would remove them. Change
    /// both in Ways to Pay."
    static func groupPricesText(_ place: String) -> String {
        String(
            localized: "\(place) has group prices, and this price would remove them. Change both in Ways to Pay.",
            comment: "kind:error"
        )
    }
}
