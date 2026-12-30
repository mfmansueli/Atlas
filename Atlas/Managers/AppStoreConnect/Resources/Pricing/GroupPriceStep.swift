//
//  GroupPriceStep.swift
//  Atlas
//

import Foundation

/// One step of a subscription's group prices: from how many seats, and what
/// each of those seats costs. Apple calls it a `subscriptionPriceTiers`
/// resource; the first seat isn't one, it pays the subscription's price.
struct GroupPriceStep: Codable, Hashable, Sendable {
    var fromSeats: Int
    /// Each seat's price, in the country's currency.
    var price: Decimal
    var pricePointID: String
}
