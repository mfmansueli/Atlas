//
//  ReportGranularityTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Weeks run Monday to Sunday and are ready on Friday; months on the 5th.
@Suite("Analytics · weeks and months")
struct ReportGranularityTests {
    private func day(_ iso: String) throws -> AnalyticsDay {
        try #require(AnalyticsDay(iso: iso))
    }

    @Test func aMonthIsReadyOnTheFifth() throws {
        #expect(try ReportGranularity.monthly.newestReady(on: day("2026-11-04")) == day("2026-09-01"))
        #expect(try ReportGranularity.monthly.newestReady(on: day("2026-11-05")) == day("2026-10-01"))
        #expect(try ReportGranularity.monthly.newestReady(on: day("2027-01-05")) == day("2026-12-01"))
        #expect(try ReportGranularity.monthly.period(from: day("2026-02-01")).last == day("2026-02-28"))
    }

    @Test func aWeekIsReadyTheFridayAfter() throws {
        // Nov 9, 2026 is a Monday.
        #expect(try ReportGranularity.weekly.firstDay(of: day("2026-11-15")) == day("2026-11-09"))
        #expect(try ReportGranularity.weekly.newestReady(on: day("2026-11-19")) == day("2026-11-02"))
        #expect(try ReportGranularity.weekly.newestReady(on: day("2026-11-20")) == day("2026-11-09"))
        #expect(try ReportGranularity.weekly.period(from: day("2026-11-09")).last == day("2026-11-15"))
    }
}
