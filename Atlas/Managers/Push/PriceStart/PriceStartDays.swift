//
//  PriceStartDays.swift
//  Atlas
//

import Foundation

/// The day this push's undated price changes start, by subscription and way
/// to pay. Apple doesn't say up front whether it wants one or which is the
/// first it takes, so its refusals tell: the first country finds out, and
/// the others go with the same day.
@MainActor
final class PriceStartDays {
    private var days: [String: String] = [:]
    /// The latest day Apple took, for the progress sheet's line.
    private(set) var accepted: String?
    /// Prices say they're the ones paid all at once (`planType`), until Apple
    /// refuses that once in the push.
    private(set) var namesPlan = true

    func reset() {
        days = [:]
        accepted = nil
        namesPlan = true
    }

    func stopNamingPlan() {
        namesPlan = false
    }

    func day(for price: SubscriptionPriceCreateRequest) -> String? {
        days[Self.key(price)]
    }

    /// Keeps the later one: several countries find out at once.
    func use(_ day: String, for price: SubscriptionPriceCreateRequest) {
        let key = Self.key(price)
        days[key] = max(day, days[key] ?? day)
    }

    /// A subscription's first monthly price may start at once while its
    /// other price can't.
    private static func key(_ price: SubscriptionPriceCreateRequest) -> String {
        "\(price.subscriptionID).\(price.plan.rawValue)"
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
