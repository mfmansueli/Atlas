//
//  AppleAdsMonth.swift
//  Atlas
//

import Foundation

/// A calendar month of popularity scores, as Apple writes it (`2026-11`).
/// Apple publishes a month on the 5th of the next one, in UTC.
/// https://developer.apple.com/documentation/apple-ads-platform-api/searchtermpopularitytimerange
struct AppleAdsMonth: Hashable, Comparable, Codable, Sendable {
    let year: Int
    let month: Int

    static let publishingDay = 5

    init(year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    /// "2026-11"; nil for anything else.
    init?(_ text: String) {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count >= 2, (1...12).contains(parts[1]) else { return nil }
        self.init(year: parts[0], month: parts[1])
    }

    /// The newest month Apple has published at `date`.
    static func latest(at date: Date) -> AppleAdsMonth {
        let today = calendar.dateComponents([.year, .month, .day], from: date)
        let current = AppleAdsMonth(year: today.year ?? 1970, month: today.month ?? 1)
        return (today.day ?? 1) >= publishingDay ? current.previous : current.previous.previous
    }

    var previous: AppleAdsMonth {
        month == 1 ? AppleAdsMonth(year: year - 1, month: 12) : AppleAdsMonth(year: year, month: month - 1)
    }

    /// "2026-11-01".
    var firstDay: String { String(format: "%04d-%02d-01", year, month) }

    /// "2026-11-30".
    var lastDay: String {
        let first = Self.calendar.date(from: DateComponents(year: year, month: month, day: 1))
        let days = first.flatMap { Self.calendar.range(of: .day, in: .month, for: $0)?.count } ?? 28
        return String(format: "%04d-%02d-%02d", year, month, days)
    }

    /// "November", with its year when that isn't this year's.
    func title(now: Date = .now, locale: Locale = .current) -> String {
        guard let first = Self.calendar.date(from: DateComponents(year: year, month: month, day: 1)) else { return firstDay }
        let isThisYear = Self.calendar.component(.year, from: now) == year
        var style = isThisYear ? Date.FormatStyle.dateTime.month(.wide) : Date.FormatStyle.dateTime.month(.wide).year()
        style.timeZone = .gmt
        style.locale = locale
        return first.formatted(style)
    }

    static func < (lhs: AppleAdsMonth, rhs: AppleAdsMonth) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
}
