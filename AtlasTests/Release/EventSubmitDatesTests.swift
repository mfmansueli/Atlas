//
//  EventSubmitDatesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The Submit sheet and an In-App Event's dates, at the view
/// model's clock (Nov 16, 12:00 GMT). Alba 1.2.0: App Store Connect
/// refused "7 Days of Gratitude" because its card was set to show from a
/// time that had passed ("Supplied date must be in the future"). Now such
/// an event stays behind with its fix, a sheet left open catches a date
/// that passes, and App Review's time only warns.
@MainActor
@Suite("Release · In-App Event dates")
struct EventSubmitDatesTests {
    typealias Data = SampleReleaseData
    typealias Events = SampleInAppEventsData

    private let release = FakeReleaseServices()
    private let queue = ChangeQueue()
    private let store = SampleReleaseData.store(.prepare)
    private let app = DebugFixtures.apps.first { $0.id == DebugFixtures.AppID.lumen } ?? DebugFixtures.apps[0]
    private let events = InAppEventsStore()
    private let claims = ProjectLinkClaimsCenter()
    private static let gmt = InAppEventDateText(timeZone: .gmt, locale: Locale(identifier: "en_GB"))

    /// The Mood Calendar, its card from `publish` (hours from now).
    private static func mood(publish hours: Double) -> InAppEvent {
        var mood = Events.mood
        mood.schedules[0].publishStart = Data.today.addingTimeInterval(hours * 3600)
        return mood
    }

    /// Lumen 1.4 with everything else ready, the Mood Calendar and lumen://
    /// claimed by the project.
    private func makeModel(mood: InAppEvent) async -> ReleaseViewModel {
        var services = ReleaseDebugScenes.services(.prepare, encryption: .exempt)
        services.inAppEvents = SampleInAppEventsServices(events: [Events.winter, mood, Events.gratitude])
        var storePage = SampleStorePageServices()
        storePage.whatsNew = Data.whatsNew.merging([Data.missingLocale: Data.suggestedWhatsNew]) { _, new in new }
        services.storePage = storePage
        release.status = Data.status(.prepare)
        services.release = release
        let push = PushController(queue: queue, history: PushHistory(), transport: FakePushTransport())
        let model = ReleaseViewModel(app: app, services: services, store: store, queue: queue, suggestions: FieldSuggestionStore(), push: push)
        model.now = { Data.today }
        model.eventsStore = events
        model.linkClaims = claims
        await model.load()
        await model.readReview(force: true)
        claims.pin(.read(folder: "/Lumen", claims: ProjectLinkClaims(schemes: ["lumen"], targets: ["Lumen"])), for: app.id)
        return model
    }

    private func row(_ model: ReleaseViewModel) -> ReviewItem? {
        model.reviewItems.first { $0.ownerID == Events.moodID }
    }

    @Test func anEventWhoseCardDateHasPassedStaysBehind() async throws {
        let mood = Self.mood(publish: -12)
        let model = await makeModel(mood: mood)
        let preflight = model.preflight(of: mood, format: Self.gmt)
        #expect(preflight.blocks)
        #expect(preflight.missing.map(\.id) == ["publishStartPassed"])
        let item = try #require(preflight.missing.first)
        #expect(item.text == """
        The card was set to show from \(Self.gmt.date(mood.schedules[0].publishStart ?? .now)), which has passed. App Store Connect only \
        takes dates in the future.
        """)
        // Fix… opens the event's page on "Shows from".
        #expect(item.need?.dateField == .publishStart)
        let row = try #require(row(model))
        #expect(row.problem?.destination == .section(.inAppEvents, .showInAppEventDates(eventID: Events.moodID, field: .publishStart)))
        #expect(!model.submitFacts.isGoing(row))
        // The version still goes, without it.
        #expect(await model.submit())
        #expect(release.plans.first?.parts.contains(ReviewItemPart(kind: .event, resourceID: Events.moodID)) == false)
    }

    @Test func aSheetLeftOpenCatchesADateThatPasses() async {
        let mood = Self.mood(publish: 0.5)
        let model = await makeModel(mood: mood)
        #expect(!model.preflight(of: mood).blocks)
        // Within App Review's 2 days: a warning, and it still goes.
        #expect(model.preflight(of: mood).reviewTime.map(\.id) == ["cardShowsSoon"])
        #expect(row(model)?.caution != nil)
        #expect(row(model).map(model.submitFacts.isGoing) == true)

        model.now = { Data.today.addingTimeInterval(3600) }
        #expect(model.preflight(of: mood).missing.map(\.id) == ["publishStartPassed"])
        #expect(row(model)?.problem != nil)
        #expect(row(model).map(model.submitFacts.isGoing) == false)
    }

    @Test func newDatesWaitingCountOncePushedFirst() async throws {
        let mood = Self.mood(publish: -12)
        let model = await makeModel(mood: mood)
        var dates = try #require(mood.dates)
        dates.publishStart = Data.today.addingTimeInterval(48 * 3600)
        try queue.upsert(#require(InAppEventChangeBuilder(appID: app.id).datesChange(to: dates, of: mood, now: Data.today, source: .you)))
        #expect(!model.preflight(of: mood).blocks)
        #expect(model.preflight(of: mood).reviewTime.isEmpty)
    }

    @Test func anEventStartingSoonWarnsAndStillGoes() async {
        let model = await makeModel(mood: InAppEventsDatesDebugScenes.soonMood)
        let preflight = model.preflight(of: InAppEventsDatesDebugScenes.soonMood)
        #expect(!preflight.blocks)
        #expect(preflight.reviewTime.map(\.id) == ["eventStartsSoon"])
        #expect(preflight.reviewTime.first?.text.hasPrefix("The event starts in 20 hours.") == true)
        #expect(row(model).map(model.submitFacts.isGoing) == true)
    }
}
#endif
