//
//  ListingTextLimit.swift
//  Atlas
//

import Foundation

/// A field's maximum length, in the unit App Store Connect counts it in.
struct ListingTextLimit: Hashable, Sendable {
    let maximum: Int
    let unit: ListingLimitUnit

    init(_ maximum: Int, unit: ListingLimitUnit = .characters) {
        self.maximum = maximum
        self.unit = unit
    }

    /// The text's length in this limit's unit.
    func count(_ text: String) -> Int {
        unit.count(text)
    }

    func isExceeded(by text: String) -> Bool {
        count(text) > maximum
    }
}
