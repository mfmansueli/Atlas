//
//  PageTestDays.swift
//  Atlas
//

import Foundation

/// A running test's days: Apple ends it after 90 at the latest.
struct PageTestDays: Hashable, Sendable {
    static let limit = 90

    var start: Date
    var calendar = Calendar.current

    /// 1 on the day it started.
    func day(on date: Date) -> Int {
        let first = calendar.startOfDay(for: start), day = calendar.startOfDay(for: date)
        return max(calendar.dateComponents([.day], from: first, to: day).day ?? 0, 0) + 1
    }

    /// The day it ends by itself.
    var end: Date { calendar.date(byAdding: .day, value: Self.limit, to: start) ?? start }

    /// "December 20".
    static func text(_ date: Date) -> String {
        date.formatted(.dateTime.month(.wide).day())
    }
}
