//
//  AppScheduledPrice.swift
//  Atlas
//

import Foundation

/// A price of the app that App Store Connect has for a later day in one
/// country or region: "$3.99 from Feb 1".
struct AppScheduledPrice: Hashable, Sendable {
    var territoryID: String
    var currencyCode: String
    var point: PricePoint
    /// "2027-02-01".
    var startDay: String

    var territory: AppTerritory { AppTerritory(id: territoryID, currencyCode: currencyCode) }

    /// "$3.99 from Feb 1".
    var text: String {
        let price = AppPriceText.price(point.customerPrice, currencyCode: currencyCode)
        return String(localized: "\(price) from \(ScheduledPrice.dayText(startDay))", comment: "kind:label")
    }
}
