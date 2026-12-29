//
//  NextUpAge.swift
//  Atlas
//

import Foundation

/// How long something has waited, in calendar days: "6 days ago".
enum NextUpAge {
    static func days(since date: Date, now: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
    }

    static func text(_ days: Int) -> String {
        switch days {
        case ...0: String(localized: "today", comment: "kind:other · how long ago, at the end of a line")
        case 1: String(localized: "1 day ago", comment: "kind:other · how long ago, at the end of a line")
        default: String(localized: "\(days) days ago", comment: "kind:other · how long ago, at the end of a line")
        }
    }
}
