//
//  WaysToPayPoint.swift
//  Atlas
//

import Foundation

/// One of Apple's prices, kept with a queued change so it opens again as it
/// was set.
struct WaysToPayPoint: Codable, Hashable, Sendable {
    var price: Decimal
    var pricePointID: String

    init(price: Decimal, pricePointID: String) {
        self.price = price
        self.pricePointID = pricePointID
    }

    /// Nil for a point Atlas made up while Apple's are read.
    init?(_ point: PricePoint) {
        guard let id = point.appStoreConnectID else { return nil }
        self.init(price: point.customerPrice, pricePointID: id)
    }
}
