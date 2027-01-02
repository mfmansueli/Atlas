//
//  ManualPriceDays.swift
//  Atlas
//

import Foundation

/// The days App Store Connect takes for a price change of the app or an
/// in-app purchase: up to the end of next year. Atlas starts at tomorrow,
/// since a change for today is one that starts right away.
enum ManualPriceDays {
    static func range(today: Date, in calendar: Calendar = .current) -> ClosedRange<Date> {
        let start = calendar.startOfDay(for: today)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        let year = calendar.component(.year, from: start) + 1
        let last = calendar.date(from: DateComponents(year: year, month: 12, day: 31)) ?? tomorrow
        return tomorrow...max(last, tomorrow)
    }

    /// The last day, as App Store Connect writes it: "2028-12-31".
    static func lastDay(today: Date, in calendar: Calendar = .current) -> String {
        PriceSchedule.day(of: range(today: today, in: calendar).upperBound, in: calendar)
    }
}
