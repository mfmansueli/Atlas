//
//  GroupPriceDraftStep.swift
//  Atlas
//

import Foundation

/// A step being written: the person may have cleared either number.
struct GroupPriceDraftStep: Identifiable, Hashable, Sendable {
    var id = UUID()
    var fromSeats: Int?
    var price: Decimal?

    init(fromSeats: Int? = nil, price: Decimal? = nil) {
        self.fromSeats = fromSeats
        self.price = price
    }

    init(_ step: GroupPriceStep) {
        self.init(fromSeats: step.fromSeats, price: step.price)
    }
}
