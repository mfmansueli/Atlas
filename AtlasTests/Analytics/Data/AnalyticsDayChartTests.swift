//
//  AnalyticsDayChartTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The charts write Apple's days, which are UTC, in any time zone. Written
/// in Brazil's own, December 16 read as December 15.
@Suite("Analytics · the days under a chart")
struct AnalyticsDayChartTests {
    private func day() throws -> AnalyticsDay { try #require(AnalyticsDay(iso: "2026-12-16")) }

    @Test func aDayIsWrittenInApplesTimeZone() throws {
        let day = try day()
        #expect(AnalyticsDay.axisFormat.timeZone == .gmt)
        #expect(day.date.formatted(AnalyticsDay.axisFormat).contains("16"))
        #expect(day.title.contains("16"))
        #expect(day.spokenTitle.contains("16"))
        #expect(day.title.count > day.spokenTitle.count, "The tooltip has the weekday too")
    }

    /// Charts' own dates fall on the Mac's midnight: east of Greenwich
    /// that's still the day before in UTC.
    @Test func theDatesUnderAChartAreItsOwnDays() throws {
        let first = try day()
        let days = (0..<56).map { first.adding($0) }
        let dates = AnalyticsDay.axisDates(days, count: 4)
        #expect(dates.map { AnalyticsDay($0).number - first.number } == [0, 14, 28, 42])
        #expect(dates.allSatisfy { AnalyticsDay($0).date == $0 }, "Midnight UTC, where the chart draws the day")
    }

    @Test func aShortChartWritesEveryDay() throws {
        let first = try day()
        #expect(AnalyticsDay.axisDates([first, first.adding(7)], count: 4) == [first.date, first.adding(7).date])
        #expect(AnalyticsDay.axisDates([], count: 4).isEmpty)
        #expect(AnalyticsDay.axisDates([first], count: 0).isEmpty)
    }
}
