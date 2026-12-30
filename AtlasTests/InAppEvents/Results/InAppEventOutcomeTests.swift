//
//  InAppEventOutcomeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// How an ended event did, from the days its card was on the App Store.
/// "Now" is Nov 16, 2026; Gratitude Week ran Oct 24 to Nov 6.
@Suite("In-App Events · results")
struct InAppEventOutcomeTests {
    private typealias Data = InAppEventsTestData

    private let event = InAppEventsTestData.gratitude

    private func archive(
        days: Int = 40, last: AnalyticsDay = AnalyticsDay(InAppEventsTestData.day(-1)), detailed: [InAppEventFact] = []
    ) throws -> EngagementArchive {
        let period = try #require(InAppEventOutcome.days(of: event))
        let read = (0..<days).map { last.adding(-$0) }
        let facts = read.map { EngagementFact(day: $0, territory: "US", source: "App Store Search", device: "iPhone", impressions: 50) }
        let events = read.filter(period.contains).map { day -> InAppEventFact in
            var fact = InAppEventFact(day: day)
            fact.pageViews = 3
            fact.opens = 1
            return fact
        }
        var archive = EngagementArchive()
        archive.apply([
            EngagementBatch(instanceID: "s", kind: .engagement, isDetailed: false, processing: last, facts: facts, eventFacts: events),
            EngagementBatch(instanceID: "d", kind: .engagement, isDetailed: true, processing: last, facts: [], eventFacts: detailed),
        ])
        return archive
    }

    /// Another event of the app over `days` around now.
    private func other(_ days: ClosedRange<Double>, name: String = "Autumn Sale") -> InAppEvent {
        var other = event
        other.id = "other"
        other.referenceName = name
        other.localizations = [InAppEventLocalization(id: "loc-o", locale: "en-US", name: name)]
        let start = Data.day(days.lowerBound)
        other.schedules = [InAppEventSchedule(publishStart: start, eventStart: start, eventEnd: Data.day(days.upperBound))]
        return other
    }

    @Test func anEventAloneCountsEveryone() throws {
        let days = try #require(InAppEventOutcome.days(of: event)).length
        let results = try #require(InAppEventOutcome.make(event, among: [event], archive: archive()).results)
        #expect(results.pageViews == 3 * days)
        #expect(results.opens == days)
        #expect(!results.isPartial)
    }

    @Test func daysSharedWithAnotherEventCountOnlyWhatNamesThisOne() throws {
        let shared = AnalyticsDay(Data.day(-10))
        var named = InAppEventFact(day: shared, title: "gratitude week")
        named.pageViews = 6
        var theirs = InAppEventFact(day: shared, title: "Autumn Sale")
        theirs.pageViews = 40
        let other = other(-12 ... -9)
        let alone = try #require(InAppEventOutcome.days(of: event)).days.filter { try !#require(InAppEventOutcome.days(of: other)).contains($0) }
        let results = try #require(InAppEventOutcome.make(event, among: [event, other], archive: archive(detailed: [named, theirs])).results)
        #expect(results.pageViews == 3 * alone.count + 6)
        #expect(results.isPartial)
    }

    @Test func twoEventsOnTheSameDaysCantBeToldApart() throws {
        let gap = try InAppEventOutcome.make(event, among: [event, other(-30 ... -5)], archive: archive()).gap
        #expect(gap == .overlaps("Autumn Sale"))
    }

    @Test func aDraftNeverTookPartOfTheDays() throws {
        var draft = other(-30 ... -5)
        draft.state = .draft
        #expect(try InAppEventOutcome.make(event, among: [event, draft], archive: archive()).results != nil)
    }

    @Test func withoutFilesItSaysWhy() throws {
        #expect(InAppEventOutcome.make(event, among: [event], archive: EngagementArchive()).gap == .noReports)
        #expect(try InAppEventOutcome.make(event, among: [event], archive: archive(days: 5)).gap == .notKept)
        #expect(try InAppEventOutcome.make(event, among: [event], archive: archive(last: AnalyticsDay(Data.day(-40)))).gap == .arriving)
    }
}
