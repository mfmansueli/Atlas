//
//  RetentionWeekBalloonTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the balloon over a week of the save rate says.
@Suite("Analytics · one week at the cancel screen")
struct RetentionWeekBalloonTests {
    private typealias Rows = ReportsTestData

    /// Each day 10 saw a message (4 stayed) and `plain` saw none (1 stayed).
    private func week(plain: Int) throws -> RetentionReport.Week {
        let facts = (4..<11).flatMap { back in
            [
                Rows.retention(back, event: "Page views", count: 10),
                Rows.retention(back, event: "Cancels", count: 6),
            ]
        } + [
            Rows.retention(4, event: "Page views", type: "No Message", name: "", id: "", count: plain),
            Rows.retention(4, event: "Cancels", type: "No Message", name: "", id: "", count: max(0, plain - 1)),
            // Still arriving: it only says which days are complete.
            Rows.retention(0, event: "Page views", count: 1),
        ]
        let report = try #require(RetentionReport.make(Rows.archive([.retention: facts]), days: 28))
        return try #require(report.weeks.last)
    }

    @Test func bothLinesHaveTheirRateAndThePeopleBehindIt() throws {
        let week = try week(plain: 50)
        let balloon = week.balloon
        #expect(balloon.title == AnalyticsText.range(Rows.last.adding(-10).date, Rows.last.adding(-4).date))
        #expect(balloon.value == "\(AnalyticsText.wholePercent(29.0 / 120)) stayed", "Everyone at the cancel screen")
        #expect(balloon.rows.map(\.name) == ["With a message", "No Message"])
        #expect(balloon.rows.map(\.value) == ["\(AnalyticsText.wholePercent(0.4)) · 28 of 70", "\(AnalyticsText.wholePercent(0.02)) · 1 of 50"])
        #expect(balloon.note == "Too few to tell: rates this small move by chance.", "1 person stayed without a message")
    }

    @Test func aWeekWithUnderFivePeopleHasCountsOnly() throws {
        let week = try week(plain: 4)
        #expect(week.noMessage == nil, "No point on the chart")
        #expect(week.balloon.rows.last?.value == "1 of 4")
    }

    @Test func nobodyIsADashNotASmallRate() {
        let week = RetentionReport.Week(last: Rows.last, withMessage: 0.4, withMessageOpened: 70, withMessageStayed: 28)
        #expect(week.balloon.rows.last?.value == "—")
        #expect(week.balloon.note == nil)
        #expect(RetentionReport.Week(last: Rows.last).balloon.value == "—")
    }
}
