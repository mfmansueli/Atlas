//
//  AppleAdsMonthTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which month's scores are the newest, and how a month is written.
@Suite("AppleAdsMonth")
struct AppleAdsMonthTests {
    private func date(_ text: String) throws -> Date {
        try Date(text, strategy: .iso8601)
    }

    @Test(arguments: [
        ("2026-12-30T12:00:00Z", 2026, 11), ("2026-12-05T00:00:00Z", 2026, 11), ("2026-12-04T23:59:59Z", 2026, 10),
        ("2027-01-04T10:00:00Z", 2026, 11), ("2027-01-05T10:00:00Z", 2026, 12), ("2027-02-03T10:00:00Z", 2026, 12),
    ])
    func aMonthComesOnThe5thOfTheNext(now: String, year: Int, month: Int) throws {
        #expect(try AppleAdsMonth.latest(at: date(now)) == AppleAdsMonth(year: year, month: month))
    }

    @Test func itsFirstAndLastDay() {
        let february = AppleAdsMonth(year: 2028, month: 2)
        #expect(february.firstDay == "2028-02-01")
        #expect(february.lastDay == "2028-02-29")
        #expect(AppleAdsMonth(year: 2026, month: 11).lastDay == "2026-11-30")
        #expect(AppleAdsMonth(year: 2026, month: 1).previous == AppleAdsMonth(year: 2025, month: 12))
    }

    @Test func readsAppleText() {
        #expect(AppleAdsMonth("2026-11") == AppleAdsMonth(year: 2026, month: 11))
        #expect(AppleAdsMonth("2026-11-01") == AppleAdsMonth(year: 2026, month: 11))
        for text in ["2026", "2026-13", "November", ""] {
            #expect(AppleAdsMonth(text) == nil, "\(text)")
        }
        #expect(AppleAdsMonth(year: 2025, month: 12) < AppleAdsMonth(year: 2026, month: 1))
    }

    @Test func theYearShowsOnlyWhenItIsntThisOne() throws {
        let locale = Locale(identifier: "en_US"), november = AppleAdsMonth(year: 2026, month: 11)
        #expect(try november.title(now: date("2026-12-30T12:00:00Z"), locale: locale) == "November")
        #expect(try november.title(now: date("2027-01-04T12:00:00Z"), locale: locale) == "November 2026")
    }
}
