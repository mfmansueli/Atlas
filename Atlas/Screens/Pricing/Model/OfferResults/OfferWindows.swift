//
//  OfferWindows.swift
//  Atlas
//

import Foundation

/// The 28 days before a change went live and the 28 from it (README-DS
/// §18.4). A change pushed during a day leaves that day out on both sides,
/// since its downloads saw both; a change scheduled for a day (an offer's
/// start, an offer that ends) is live from that day's start.
struct OfferWindows: Hashable, Sendable {
    /// Each side's length.
    static let length = 28

    /// The first day after the change.
    var firstAfter: AnalyticsDay
    /// The 28 days before it.
    var before: AnalyticsPeriod

    /// From when the change went live: `scheduled` for a day it was set to
    /// start on, else the moment it was pushed.
    init(live date: Date, scheduled: Bool) {
        let day = AnalyticsDay(date)
        firstAfter = scheduled ? day : day.adding(1)
        before = AnalyticsPeriod(ending: day.adding(-1), length: Self.length)
    }

    /// The days after it the reports cover so far: up to 28, ending on
    /// `settled`; nil before the first one is settled.
    func after(settled: AnalyticsDay?) -> AnalyticsPeriod? {
        guard let settled, settled >= firstAfter else { return nil }
        return AnalyticsPeriod(first: firstAfter, last: min(settled, firstAfter.adding(Self.length - 1)))
    }

    /// "Day 7 of 28" on `today`; 0 before it went live.
    func day(on today: Date) -> Int {
        min(max(AnalyticsDay(today).number - firstAfter.number + 1, 0), Self.length)
    }

    /// Whether it's live on `today`.
    func isLive(on today: Date) -> Bool {
        AnalyticsDay(today) >= firstAfter
    }
}
