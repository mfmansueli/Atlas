//
//  ScheduledPrice.swift
//  Atlas
//

import Foundation

/// A price App Store Connect already has for a later day in one territory,
/// as Pricing shows it: "¥800 from Jan 5". Today's price stays until then.
struct ScheduledPrice: Hashable, Sendable {
    /// What a push needs to take it away or put another in its place.
    var resource: ScheduledSubscriptionPrice
    var point: PricePoint

    var customerPrice: Decimal { point.customerPrice }

    /// "Jan 5", in GMT, as App Store Connect gives the day.
    var dayText: String {
        AnalyticsDay(iso: resource.startDay).map { PriceTestText.shortDate($0.date) } ?? resource.startDay
    }

    /// "¥800 from Jan 5".
    func text(in currency: CurrencyFormat) -> String {
        String(localized: "\(currency.format(customerPrice)) from \(dayText)", comment: "kind:label")
    }
}
