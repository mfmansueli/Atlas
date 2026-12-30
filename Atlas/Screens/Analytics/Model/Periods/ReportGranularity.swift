//
//  ReportGranularity.swift
//  Atlas
//

import Foundation

/// The two longer files Apple makes beside the daily ones. A week's or a
/// month's file is worked out over the whole week or month: someone who came
/// alone on each of five days counts there and in no daily file, and its
/// noise was added once. So they're read on their own and never added to
/// daily numbers.
/// https://developer.apple.com/documentation/analytics-reports/privacy
enum ReportGranularity: String, Hashable, Sendable, Codable, CaseIterable {
    case weekly = "WEEKLY"
    case monthly = "MONTHLY"

    /// How many are kept: Apple's own files are gone after 35 days.
    var kept: Int {
        switch self {
        case .weekly: 26
        case .monthly: 24
        }
    }

    /// The week (Monday to Sunday) or month starting on `first`, which is
    /// how Apple dates the rows.
    func period(from first: AnalyticsDay) -> AnalyticsPeriod {
        switch self {
        case .weekly:
            return AnalyticsPeriod(first: first, last: first.adding(6))
        case .monthly:
            let next = Calendar.gmtGregorian.date(byAdding: .month, value: 1, to: first.date) ?? first.date
            return AnalyticsPeriod(first: first, last: AnalyticsDay(next).adding(-1))
        }
    }

    /// The first day of the week or month `day` is in.
    func firstDay(of day: AnalyticsDay) -> AnalyticsDay {
        switch self {
        case .weekly:
            // 1970-01-01, day 0, was a Thursday: its Monday is day -3.
            return day.adding(-((day.number + 3) % 7))
        case .monthly:
            let calendar = Calendar.gmtGregorian
            return calendar.date(from: calendar.dateComponents([.year, .month], from: day.date)).map { AnalyticsDay($0) } ?? day
        }
    }

    /// The day Apple has the file by: the Friday after the week, the 5th of
    /// the month after.
    func readyDay(from first: AnalyticsDay) -> AnalyticsDay {
        period(from: first).last.adding(5)
    }

    /// The first day of the newest week or month whose file is ready on `today`.
    func newestReady(on today: AnalyticsDay) -> AnalyticsDay {
        var first = firstDay(of: today)
        repeat { first = firstDay(of: first.adding(-1)) } while readyDay(from: first) > today
        return first
    }
}
