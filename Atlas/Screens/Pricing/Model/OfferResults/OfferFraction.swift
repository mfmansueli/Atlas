//
//  OfferFraction.swift
//  Atlas
//

import Foundation

/// A count of a total, e.g. 0 trial starts of 24 downloads.
struct OfferFraction: Hashable, Sendable {
    var count: Int
    var total: Int

    static let empty = OfferFraction(count: 0, total: 0)

    /// `count ÷ total`; nil without a total.
    var value: Double? {
        total > 0 ? Double(min(count, total)) / Double(total) : nil
    }

    /// "0 of 24".
    var ofText: String {
        String(localized: "\(AnalyticsText.count(count)) of \(AnalyticsText.count(total))")
    }
}
