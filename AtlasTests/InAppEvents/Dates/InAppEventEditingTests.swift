//
//  InAppEventEditingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What Apple lets change on an approved or live event (App Store Connect
/// Help, "Manage events"), at Nov 16, 12:00 GMT.
@MainActor
@Suite("In-App Events · what can change")
struct InAppEventEditingTests {
    typealias Data = InAppEventsTestData

    private let queue = ChangeQueue()
    private let builder = InAppEventChangeBuilder(appID: Data.app.id)

    static func event(_ state: InAppEventState, publish: Double = 8, start: Double = 15, end: Double = 40) -> InAppEvent {
        var event = Data.winter
        event.state = state
        event.localizations.removeLast()
        event.schedules = [InAppEventSchedule(
            territories: ["USA", "DEU"], publishStart: Data.day(publish), eventStart: Data.day(start), eventEnd: Data.day(end)
        )]
        return event
    }

    private func makeModel(_ event: InAppEvent) async -> InAppEventsViewModel {
        let model = InAppEventsViewModel(app: Data.app, services: FakeInAppEventsServices([event]), store: InAppEventsStore(), queue: queue)
        model.now = { Data.now }
        await model.load()
        model.select(event.id)
        return model
    }

    @Test(arguments: [
        (InAppEventState.draft, 8.0, 15.0, ["deepLink", "purpose", "priority", "primaryLocale", "publishStart", "eventStart", "eventEnd"]),
        (.rejected, 8, 15, ["deepLink", "purpose", "priority", "primaryLocale", "publishStart", "eventStart", "eventEnd"]),
        (.waitingForReview, 8, 15, []),
        (.inReview, 8, 15, []),
        (.accepted, 8, 15, []),
        (.approved, 8, 15, ["priority", "publishStart", "eventStart", "eventEnd"]),
        // Its card shows, whatever App Store Connect's state says yet.
        (.approved, -1, 5, ["eventStart", "eventEnd"]),
        (.published, -1, 5, ["eventStart", "eventEnd"]),
        (.published, -5, -1, ["eventEnd"]),
        (.past, -40, -35, []),
        (.archived, -40, -35, []),
    ])
    func eachStateLeavesWhatAppleSays(state: InAppEventState, publish: Double, start: Double, names: [String]) {
        #expect(InAppEventEditing(Self.event(state, publish: publish, start: start), now: Data.now).names == names)
    }

    @Test func anEventWhoseEndPassedIsOver() {
        #expect(InAppEventEditing(Self.event(.published, publish: -9, start: -5, end: -1), now: Data.now).names.isEmpty)
    }

    // MARK: - The change

    @Test func aStartedEventsEndMovesAndTheRestStays() throws {
        let event = Self.event(.published, publish: -5, start: -1, end: 10)
        var dates = try #require(event.dates)
        dates.eventEnd = Data.day(20)
        let change = try #require(builder.datesChange(to: dates, of: event, now: Data.now, source: .you))
        #expect(!change.isBlocked)
        #expect(InAppEventChangeBuilder.datesValue(in: change) == dates)

        // Its start is behind it.
        dates.eventStart = Data.day(1)
        #expect(builder.datesChange(to: dates, of: event, now: Data.now, source: .you) == nil)
    }

    @Test func aNewEndThatPassedOrRunsTooLongIsBlocked() throws {
        let event = Self.event(.published, publish: -5, start: -1, end: 10)
        var dates = try #require(event.dates)
        dates.eventEnd = Data.day(-0.5)
        #expect(dates.broken(now: Data.now, changing: [.eventEnd]) == [.eventEndPassed])
        #expect(builder.datesChange(to: dates, of: event, now: Data.now, source: .you)?.blockedReason?.hasSuffix("has passed.") == true)
        dates.eventEnd = Data.day(31)
        #expect(dates.broken(now: Data.now, changing: [.eventEnd]) == [.eventTooLong])
    }

    @Test func aShownCardsStartStaysWithin14Days() throws {
        let event = Self.event(.published, publish: -5, start: 5, end: 10)
        var dates = try #require(event.dates)
        #expect(dates.broken(now: Data.now, changing: [.eventStart, .eventEnd]).isEmpty)
        dates.eventStart = Data.day(10)
        dates.eventEnd = Data.day(12)
        #expect(dates.broken(now: Data.now, changing: [.eventStart, .eventEnd]) == [.eventStartTooLate])
        #expect(InAppEventDateRule.eventStartTooLate.text(dates) == "The event would start 15 days after its card began to show. Apple allows 14 days at most.")
        dates.eventStart = Data.day(-1)
        #expect(dates.broken(now: Data.now, changing: [.eventStart, .eventEnd]) == [.eventStartPassed])
    }

    // MARK: - The page

    @Test func anApprovedEventsPriorityIsQueuedAndItsPurposeIsnt() async {
        let event = Self.event(.approved)
        let model = await makeModel(event)
        model.setDetail(.priority, to: "HIGH", of: event)
        #expect(model.detailValue(.priority, of: event) == "HIGH")
        model.setDetail(.purpose, to: InAppEventPurpose.attractNewUsers.rawValue, of: event)
        #expect(queue.changes(for: Data.app.id, section: .inAppEvents).map(\.title) == ["Priority"])
        #expect(model.footerText == "Approved. Its dates and priority can still change.")
    }

    @Test func aLiveEventsPageKeepsTheCardsDate() async {
        let event = Self.event(.published, publish: -5, start: 5, end: 10)
        let model = await makeModel(event)
        model.setDate(.publishStart, to: Data.day(1), of: event)
        #expect(model.queuedDates(of: event) == nil)
        model.setDate(.eventEnd, to: Data.day(12), of: event)
        #expect(model.dates(of: event)?.eventEnd == Data.day(12))
        #expect(model.dateProblems(of: event).isEmpty)
        #expect(model.editing(of: event).note == "Its card is on the App Store: only the start and end can change.")
        #expect(model.footerText == "On the App Store.", "The dates say what can change, once")
    }

    @Test func aLiveEventsOwnDatesAreNeverAProblem() async {
        let event = Self.event(.published, publish: -40, start: -35, end: 5)
        let model = await makeModel(event)
        #expect(model.dateProblems(of: event).isEmpty)
        #expect(model.suggestedPublishStart(of: event) == nil)
    }
}
