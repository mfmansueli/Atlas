//
//  ManualPrice.swift
//  Atlas
//

import Foundation

/// One price set by hand in a price schedule (`AppPriceV2InlineCreate`,
/// `InAppPurchasePriceInlineCreate`): a country or region, Apple's price
/// point there and the days it's for. Days are App Store Connect's
/// ("2027-02-01").
struct ManualPrice: Codable, Hashable, Sendable {
    /// e.g. "USA".
    var territoryID: String
    var pricePointID: String
    /// Nil: in effect already.
    var startDay: String?
    /// The first day without it; nil: until something else is set.
    var endDay: String?
}
