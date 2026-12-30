//
//  ResultNoticeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Board 98: Results' first and final notifications, each sent once,
/// title at most 6 words, body at most 14 and ending with the app.
@Suite("Results · notifications")
struct ResultNoticeTests {
    private let live = Date(timeIntervalSince1970: 1_794_916_800)

    private func entry(day: Int, verdict: Verdict? = .worse, kind: ChangeKind = .screenshots) -> ResultEntry {
        let now = Calendar.current.date(byAdding: .day, value: day - 1, to: live) ?? live
        let change = MeasuredChange(id: "c", date: live, kind: kind, title: "US price", localeCodes: ["en-US"])
        return ResultEntry(
            change: change, stage: .live(ResultReading(live: live, now: now)), verdict: verdict, howSure: .fairlySure,
            title: "", why: ""
        )
    }

    private func words(_ text: String) -> Int {
        text.split(separator: " ").count
    }

    @Test func nothingIsSentInTheFirstWeek() {
        #expect(ResultNotice.due([entry(day: 5)], appName: "Alba", sent: []).isEmpty)
    }

    @Test func theFirstReadingIsSentOnce() throws {
        let notice = try #require(ResultNotice.due([entry(day: 8)], appName: "Alba", sent: []).first)
        #expect(notice.kind == .first)
        #expect(notice.title == "First reading: new screenshots")
        #expect(notice.body == "Page opens from search look lower (fairly sure). Day 8 of 28 in Alba.")
        #expect(words(notice.title) <= 6)
        #expect(words(notice.body) <= 14)
        #expect(notice.notifierKind == .resultFirst)
        #expect(ResultNotice.due([entry(day: 9)], appName: "Alba", sent: [notice.identifier]).isEmpty)
    }

    @Test func theFinalReadingAsksToKeepOrRestore() throws {
        let notice = try #require(ResultNotice.due([entry(day: 28)], appName: "Alba", sent: ["result.first.c"]).first)
        #expect(notice.kind == .final)
        #expect(notice.title == "Screenshots: worse, fairly sure")
        #expect(notice.body.hasSuffix("after 28 days. Keep or restore in Alba."))
        #expect(notice.identifier == "result.final.c")
    }

    @Test func aSearchTextIsAboutHowOftenSearchShowsTheApp() throws {
        let notice = try #require(ResultNotice.due([entry(day: 8, verdict: .better, kind: .searchText)], appName: "Alba", sent: []).first)
        #expect(notice.title == "First reading: new search text")
        #expect(notice.body == "Search impressions look higher (fairly sure). Day 8 of 28 in Alba.")
    }

    @Test func twentyEightDaysThatCantTellSaySo() throws {
        let notice = try #require(ResultNotice.due([entry(day: 28, verdict: .tooFew)], appName: "Alba", sent: []).first)
        #expect(notice.body == "28 days brought too few people to tell in Alba.")
    }

    /// Apple finishes a day's numbers three days later.
    @Test func theFinalNoticeWaitsForApplesLastDays() {
        var last = entry(day: 28)
        let days = AnalyticsPeriod(ending: AnalyticsDay(live).adding(24), length: 25)
        last.result = ChangeResult(
            change: last.change, state: .measuring(day: 25, ends: live), before: days.previous, after: days,
            main: ChangeResult.Side(title: "", comparison: PeriodComparison(outcome: .same, points: nil, zScore: 0)), others: [], beforeDays: 25
        )
        #expect(ResultNotice.due([last], appName: "Alba", sent: ["result.first.c"]).isEmpty)
    }

    @Test func aPriceSaysWhenItsReadNext() throws {
        let notice = try #require(ResultNotice.due([entry(day: 8, verdict: nil, kind: .prices)], appName: "Alba", sent: []).first)
        #expect(notice.title == "US price: read in Pricing")
        #expect(notice.body.hasPrefix("8 days of 28 in Alba. Next reading"))
    }

    @Test func noReportsYetSendsNothing() {
        #expect(ResultNotice.due([entry(day: 10, verdict: .tooEarly)], appName: "Alba", sent: []).isEmpty)
    }
}
