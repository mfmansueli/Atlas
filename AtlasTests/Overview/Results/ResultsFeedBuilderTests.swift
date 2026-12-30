//
//  ResultsFeedBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Board 98: Results reads each change from the day it went live, says
/// which day of 28, and gives a verdict only once a week has passed.
@Suite("Results · the feed")
struct ResultsFeedBuilderTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    private func date(_ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12)) ?? .now
    }

    private func change(_ id: String, kind: ChangeKind = .screenshots, live: Date, waiting: String? = nil, count: Int = 1) -> MeasuredChange {
        var change = MeasuredChange(id: id, date: live, kind: kind, title: "New screenshots · English (U.S.)", localeCodes: ["en-US"])
        change.waitingVersion = waiting
        change.changeCount = count
        return change
    }

    private func input(_ changes: [MeasuredChange], now: Date) -> ResultsFeedBuilder.Input {
        ResultsFeedBuilder.Input(changes: changes, appName: "Alba", now: now, calendar: calendar)
    }

    // MARK: - The reading's day

    @Test func dayTwelveSaysWhenTheFinalReadingIs() {
        let reading = ResultReading(live: date(11, 17), now: date(11, 28), calendar: calendar)
        #expect(reading.day == 12)
        #expect(!reading.isEarly)
        #expect(!reading.isFinal)
        #expect(calendar.component(.day, from: reading.finalReading) == 14)
        #expect(reading.line.hasSuffix("day 12 of 28 · final reading \(ResultReading.dayText(date(12, 14)))"))
    }

    @Test func dayOneWaitsForTheFirstReading() {
        let reading = ResultReading(live: date(11, 29), now: date(11, 29), calendar: calendar)
        #expect(reading.day == 1)
        #expect(reading.isEarly)
        #expect(reading.line.hasPrefix("Day 1 of 28 · first reading \(ResultReading.dayText(date(12, 6)))"))
    }

    @Test func dayTwentyEightIsFinalAndStaysThere() {
        let reading = ResultReading(live: date(11, 1), now: date(12, 10), calendar: calendar)
        #expect(reading.day == 28)
        #expect(reading.isFinal)
        #expect(reading.elapsed == 39)
        #expect(reading.line.hasSuffix("final reading, day 28 of 28"))
    }

    // MARK: - Rows

    @Test func aPushStillWaitingForItsVersionIsntRead() throws {
        let waiting = change("w", live: date(11, 29), waiting: "1.2.2", count: 4)
        let entry = try #require(ResultsFeedBuilder.entry(for: waiting, input: input([waiting], now: date(11, 29))))
        #expect(entry.verdict == .waitingToGoLive)
        #expect(entry.isWaiting)
        #expect(entry.why == "Pushed \(ResultReading.dayText(date(11, 29))) with 3 other changes; reading starts when they go live.")
    }

    @Test func theFirstWeekIsTooEarly() throws {
        let early = change("e", live: date(11, 25))
        let entry = try #require(ResultsFeedBuilder.entry(for: early, input: input([early], now: date(11, 28))))
        #expect(entry.verdict == .tooEarly)
        #expect(entry.why == "On the App Store since \(ResultReading.dayText(date(11, 25))); Atlas needs at least 7 days.")
        #expect(!entry.needsDecision)
    }

    @Test func aPriceAfterItsFirstWeekIsPricingsToRead() throws {
        var price = change("p", kind: .prices, live: date(11, 10))
        price.localeCodes = []
        let entry = try #require(ResultsFeedBuilder.entry(for: price, input: input([price], now: date(11, 28))))
        #expect(entry.verdict == nil)
        #expect(entry.why == "Pricing → Results reads it country by country.")
    }

    @Test func aLongFinishedChangeLeavesTheFeed() {
        let old = change("o", live: date(9, 1))
        #expect(ResultsFeedBuilder.entry(for: old, input: input([old], now: date(11, 28))) == nil)
    }

    @Test func noReportsYetSaysSo() throws {
        let live = change("l", live: date(11, 10))
        let entry = try #require(ResultsFeedBuilder.entry(for: live, input: input([live], now: date(11, 28))))
        #expect(entry.verdict == .tooEarly)
        #expect(entry.why == "Apple’s reports for these days haven’t arrived yet.")
    }

    // MARK: - Verdicts and context

    /// A lean isn't a reason to go back to the old text.
    @Test func aDifferenceThatCouldBeChanceIsNeverWorse() {
        let leaning = PeriodComparison(outcome: .same, points: -1, zScore: -1.4)
        #expect(ResultsFeedBuilder.verdict(for: leaning, isFinal: false) == (.tooEarly, nil))
        #expect(ResultsFeedBuilder.verdict(for: leaning, isFinal: true) == (.same, .notVerySure))
        #expect(ResultsFeedBuilder.verdict(for: .tooFew, isFinal: false).0 == .tooEarly)
        #expect(ResultsFeedBuilder.verdict(for: .tooFew, isFinal: true).0 == .tooFew)
        #expect(ResultsFeedBuilder.verdict(for: PeriodComparison(outcome: .higher(.sure), points: 2, zScore: 3), isFinal: false).0 == .better)
    }

    @Test func otherChangesInTheSameDaysAreCountedOneByOne() {
        let main = change("main", live: date(11, 17))
        let near = change("near", kind: .pageText, live: date(11, 20), count: 22)
        let far = change("far", kind: .pageText, live: date(8, 1), count: 5)
        let waiting = change("waiting", live: date(11, 18), waiting: "1.2.2", count: 3)
        #expect(ResultsFeedBuilder.otherChanges(around: main, in: [main, near, far, waiting], calendar: calendar) == 22)
    }

    @Test func worseAndUndecidedComesFirst() {
        var worse = ResultEntry(
            change: change("worse", live: date(11, 1)), stage: .live(ResultReading(live: date(11, 1), now: date(11, 28), calendar: calendar)),
            verdict: .worse, title: "", why: ""
        )
        let newer = ResultEntry(change: change("newer", live: date(11, 27)), stage: .waiting(version: "1.2.2"), verdict: .waitingToGoLive, title: "", why: "")
        #expect(worse.needsDecision)
        worse.isKept = true
        #expect(!worse.needsDecision)
        #expect(worse.accessibilityText.hasSuffix("Day 28 of 28"))
        #expect(newer.tone == .accent)
    }

    @Test func theRowReadsItsTitleVerdictAndDay() {
        let entry = ResultEntry(
            change: change("s", live: date(11, 17)), stage: .live(ResultReading(live: date(11, 17), now: date(11, 28), calendar: calendar)),
            verdict: .worse, howSure: .notVerySure, title: "Search taps halved since the new screenshots", why: ""
        )
        #expect(entry.accessibilityText == "Search taps halved since the new screenshots. Worse, Not very sure. Day 12 of 28")
    }

    @Test func theTitleSaysHowFarItMoved() {
        let halved = ResultWords.title(metric: "Search taps", change: "the new screenshots", before: 0.14, after: 0.07, verdict: .worse)
        #expect(halved == "Search taps halved since the new screenshots")
        let wentUp = ResultWords.title(metric: "Downloads", change: "the new page text", before: 0.2, after: 0.25, verdict: .better)
        #expect(wentUp == "Downloads went up since the new page text")
    }
}
