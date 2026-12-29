//
//  PriceTestNeedsTwoDates.swift
//  Atlas
//

import Foundation

/// Starting a price test of an approved subscription. It sends the test price and
/// the old price's return on day 28, both dated, and Apple keeps one
/// scheduled change per country: the test price would go in with nothing
/// to bring the old one back, so neither is sent.
struct PriceTestNeedsTwoDates: LocalizedError {
    var errorDescription: String? {
        String(
            localized: "Apple keeps one scheduled price per country, and a price test needs two. No price changed.",
            comment: "kind:error"
        )
    }
}
