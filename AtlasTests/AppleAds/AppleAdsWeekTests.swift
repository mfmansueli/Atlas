//
//  AppleAdsWeekTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's weeks: Sunday to Saturday, out on the Monday after at 07:00 UTC.
@Suite("AppleAdsWeek")
struct AppleAdsWeekTests {
    private static func date(_ text: String) throws -> Date {
        try #require(ISO8601DateFormatter().date(from: text))
    }

    @Test(arguments: [
        // A Friday: the week that ended the Saturday before.
        ("2027-01-01T12:00:00Z", "2026-12-20", "2026-12-26"),
        // Monday before and after Apple publishes.
        ("2026-12-28T06:59:00Z", "2026-12-13", "2026-12-19"),
        ("2026-12-28T07:00:00Z", "2026-12-20", "2026-12-26"),
        // Sunday: the week that ended yesterday isn't out yet.
        ("2026-12-27T23:00:00Z", "2026-12-13", "2026-12-19"),
        ("2027-01-04T08:00:00Z", "2026-12-27", "2027-01-02"),
    ])
    func theNewestWeekApplePublished(now: String, first: String, last: String) throws {
        let week = try AppleAdsWeek.latest(at: Self.date(now))
        #expect(week.firstDay == first)
        #expect(week.lastDay == last)
    }

    @Test func theWeekBefore() throws {
        let week = try AppleAdsWeek.latest(at: Self.date("2027-01-04T08:00:00Z")).previous
        #expect(week.firstDay == "2026-12-20")
        #expect(week.lastDay == "2026-12-26")
    }

    @Test func itsTitleNamesTheMonthOnce() throws {
        let locale = Locale(identifier: "en_US")
        let week = try AppleAdsWeek.latest(at: Self.date("2027-01-04T08:00:00Z"))
        #expect(week.previous.title(locale: locale) == "December 20 to 26")
        #expect(week.title(locale: locale) == "December 27 to January 2")
    }
}
