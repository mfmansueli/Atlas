//
//  ResultReading.swift
//  Atlas
//

import Foundation

/// Where a live change is in its 28 days (board 98): day N counts from the
/// day it went live (day 1), the first reading comes after a full week and the
/// final one on day 28. “Since Nov 17 · day 12 of 28 · final reading Dec 14”.
struct ResultReading: Hashable, Sendable {
    /// Days each change is read.
    static let window = 28
    /// Days before a reading says anything.
    static let firstDays = 7

    var live: Date
    /// 1…28.
    var day: Int
    /// Days since it went live, past 28 too: day 1 is 0.
    var elapsed: Int
    var firstReading: Date
    var finalReading: Date

    init(live: Date, now: Date, calendar: Calendar = .current) {
        let start = calendar.startOfDay(for: live)
        let elapsed = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: now)).day ?? 0
        self.live = live
        self.elapsed = elapsed
        day = min(max(elapsed + 1, 1), Self.window)
        firstReading = calendar.date(byAdding: .day, value: Self.firstDays, to: start) ?? live
        finalReading = calendar.date(byAdding: .day, value: Self.window - 1, to: start) ?? live
    }

    /// Seven days live or fewer: nothing to say yet.
    var isEarly: Bool { day <= Self.firstDays }
    var isFinal: Bool { day >= Self.window }
    /// More than seven days: the first reading is out.
    var hasFirstReading: Bool { !isEarly }

    /// The row's context line.
    var line: String {
        let liveDay = Self.dayText(live)
        if isFinal {
            return String(
                localized: "Since \(liveDay) · final reading, day \(Self.window) of \(Self.window)", comment: "kind:hint · Results row, a final reading"
            )
        }
        if isEarly {
            return String(
                localized: "Day \(day) of \(Self.window) · first reading \(Self.dayText(firstReading))", comment: "kind:hint · Results row, too early"
            )
        }
        return String(
            localized: "Since \(liveDay) · day \(day) of \(Self.window) · final reading \(Self.dayText(finalReading))",
            comment: "kind:hint · Results row, a reading under way"
        )
    }

    /// "Day 12 of 28", for VoiceOver.
    var dayText: String {
        String(localized: "Day \(day) of \(Self.window)", comment: "kind:accessibility-label · Results row")
    }

    /// "Nov 17".
    static func dayText(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }
}
