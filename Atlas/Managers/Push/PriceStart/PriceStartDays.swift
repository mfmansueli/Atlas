//
//  PriceStartDays.swift
//  Atlas
//

import Foundation

/// The day this push's undated price changes start, by subscription. Apple
/// doesn't say up front whether it wants one or which is the first it
/// takes, so its refusals tell: the first country finds out, and the
/// others go with the same day.
@MainActor
final class PriceStartDays {
    private var days: [String: String] = [:]
    /// The latest day Apple took, for the progress sheet's line.
    private(set) var accepted: String?

    func reset() {
        days = [:]
        accepted = nil
    }

    func day(for subscriptionID: String) -> String? {
        days[subscriptionID]
    }

    /// Keeps the later one: several countries find out at once.
    func use(_ day: String, for subscriptionID: String) {
        days[subscriptionID] = max(day, days[subscriptionID] ?? day)
    }

    func noteAccepted(_ day: String) {
        accepted = max(day, accepted ?? day)
    }

    /// The day to try after Apple refused `tried` (nil: no day): tomorrow
    /// for a first price it won't take again, else the day it names. nil
    /// when the refusal is about something else.
    static func next(after refusal: AppStoreConnectError, tried: String?, today: Date) -> String? {
        guard let tried else {
            return refusal.isFirstPriceRefusal ? AnalyticsDay(today).adding(1).iso : nil
        }
        // The days compare as text: "2026-12-30".
        guard let earliest = refusal.earliestStartDay, earliest > tried else { return nil }
        return earliest
    }
}
