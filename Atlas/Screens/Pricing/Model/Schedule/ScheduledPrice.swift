//
//  ScheduledPrice.swift
//  Atlas
//

import Foundation

/// A price App Store Connect already has for a later day in one territory,
/// as Pricing shows it: "¥800 from Jan 5". Today's price stays until then.
struct ScheduledPrice: Hashable, Sendable {
    /// A subscription's: what a push needs to take it away or put another
    /// in its place. An in-app purchase's is part of its price schedule.
    var resource: ScheduledSubscriptionPrice?
    /// "2027-01-05".
    var startDay: String
    var point: PricePoint

    init(resource: ScheduledSubscriptionPrice, point: PricePoint) {
        self.resource = resource
        startDay = resource.startDay
        self.point = point
    }

    init(startDay: String, point: PricePoint) {
        self.startDay = startDay
        self.point = point
    }

    var customerPrice: Decimal { point.customerPrice }

    /// "Jan 5", in GMT, as App Store Connect gives the day.
    var dayText: String { Self.dayText(startDay) }

    static func dayText(_ day: String) -> String {
        AnalyticsDay(iso: day).map { PriceTestText.shortDate($0.date) } ?? day
    }

    /// "¥800 from Jan 5".
    func text(in currency: CurrencyFormat) -> String {
        String(localized: "\(currency.format(customerPrice)) from \(dayText)", comment: "kind:label")
    }
}
