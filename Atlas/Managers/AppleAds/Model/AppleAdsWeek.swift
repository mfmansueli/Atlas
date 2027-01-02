//
//  AppleAdsWeek.swift
//  Atlas
//

import Foundation

/// A week of searched words, Sunday to Saturday in UTC, as Apple counts
/// them. Apple publishes a week on the Monday after it, at 07:00 UTC.
/// https://developer.apple.com/documentation/apple-ads-platform-api/searchtermpopularitytimerange
struct AppleAdsWeek: Hashable, Sendable {
    /// The Sunday it starts on, at midnight UTC.
    let sunday: Date

    static let publishingHour = 7

    /// The newest week Apple has published at `date`.
    static func latest(at date: Date) -> AppleAdsWeek {
        let published = calendar.date(byAdding: .hour, value: -publishingHour, to: date) ?? date
        let day = calendar.startOfDay(for: published)
        // Sunday is 1, Monday 2: back to the Monday, then to the Sunday
        // that started the week before it.
        let sinceMonday = (calendar.component(.weekday, from: day) + 5) % 7
        return AppleAdsWeek(sunday: calendar.date(byAdding: .day, value: -sinceMonday - 8, to: day) ?? day)
    }

    var previous: AppleAdsWeek {
        AppleAdsWeek(sunday: Self.calendar.date(byAdding: .day, value: -7, to: sunday) ?? sunday)
    }

    var saturday: Date { Self.calendar.date(byAdding: .day, value: 6, to: sunday) ?? sunday }

    /// "2026-12-20".
    var firstDay: String { Self.text(sunday) }

    /// "2026-12-26".
    var lastDay: String { Self.text(saturday) }

    /// "December 20 to 26", or "December 27 to January 2".
    func title(locale: Locale = .current) -> String {
        var long = Date.FormatStyle.dateTime.month(.wide).day()
        long.timeZone = .gmt
        long.locale = locale
        var short = Date.FormatStyle.dateTime.day()
        short.timeZone = .gmt
        short.locale = locale
        let endsInItsMonth = Self.calendar.isDate(sunday, equalTo: saturday, toGranularity: .month)
        let first = sunday.formatted(long), last = saturday.formatted(endsInItsMonth ? short : long)
        return String(localized: "\(first) to \(last)", comment: "kind:label")
    }

    private static func text(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
}
