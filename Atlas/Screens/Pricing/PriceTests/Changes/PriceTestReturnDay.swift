//
//  PriceTestReturnDay.swift
//  Atlas
//

import Foundation

/// A price test an earlier Atlas queued carries the old prices' return in
/// the same item, with this in place of its start day. Apple keeps one
/// scheduled price per country, so the push leaves those out: the old prices
/// go in an item of their own once the test has started
/// (`PriceTestReturn`).
enum PriceTestReturnDay {
    static let token = "{priceTestReturnDay}"

    static func isPlaceholder(_ price: SubscriptionPriceCreateRequest) -> Bool {
        price.startDay == token
    }
}
