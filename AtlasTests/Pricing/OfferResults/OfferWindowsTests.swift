//
//  OfferWindowsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Offer results: windows from the live date")
struct OfferWindowsTests {
    private let pushed = PricingSampleData.date("2026-11-05").addingTimeInterval(17 * 3600)

    @Test("A push leaves its own day out on both sides")
    func pushLeavesItsDayOut() {
        let windows = OfferWindows(live: pushed, scheduled: false)
        #expect(windows.firstAfter == AnalyticsDay(PricingSampleData.date("2026-11-06")))
        #expect(windows.before.last == AnalyticsDay(PricingSampleData.date("2026-11-04")))
        #expect(windows.before.length == OfferWindows.length)
        #expect(windows.before.first == AnalyticsDay(PricingSampleData.date("2026-10-08")))
    }

    @Test("A scheduled start is live from that day")
    func scheduledIsLiveFromItsDay() {
        let windows = OfferWindows(live: PricingSampleData.date("2026-11-05"), scheduled: true)
        #expect(windows.firstAfter == AnalyticsDay(PricingSampleData.date("2026-11-05")))
        #expect(windows.before.last == AnalyticsDay(PricingSampleData.date("2026-11-04")))
    }

    @Test("After covers the settled days, at most 28")
    func afterStopsAtTwentyEight() {
        let windows = OfferWindows(live: pushed, scheduled: false)
        #expect(windows.after(settled: nil) == nil)
        #expect(windows.after(settled: AnalyticsDay(PricingSampleData.date("2026-11-05"))) == nil)
        let some = windows.after(settled: AnalyticsDay(PricingSampleData.date("2026-11-24")))
        #expect(some?.length == 19)
        let all = windows.after(settled: AnalyticsDay(PricingSampleData.date("2027-01-30")))
        #expect(all?.length == OfferWindows.length)
        #expect(all?.last == windows.firstAfter.adding(OfferWindows.length - 1))
    }

    @Test("Day N of 28 counts from the first day after, clamped")
    func dayIsClamped() {
        let windows = OfferWindows(live: pushed, scheduled: false)
        #expect(windows.day(on: PricingSampleData.date("2026-11-04")) == 0)
        #expect(windows.day(on: PricingSampleData.date("2026-11-06")) == 1)
        #expect(windows.day(on: PricingSampleData.date("2026-11-12")) == 7)
        #expect(windows.day(on: PricingSampleData.date("2027-03-01")) == OfferWindows.length)
        #expect(!windows.isLive(on: PricingSampleData.date("2026-11-05")))
        #expect(windows.isLive(on: PricingSampleData.date("2026-11-06")))
    }
}
