//
//  SubmitAfterPushTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The Submit sheet after a push that changed an In-App Event's dates.
/// Alba, Nov 19: the person pushed new dates for "7 Days of Gratitude"
/// (0 failures), yet the sheet still asked them to fix the dates. Now
/// Submit pushes first and reads the events the push wrote before it
/// sends; what App Store Connect refused is forgotten once the event
/// changed; a read during Submit keeps the person's choices.
@MainActor
@Suite("Release · Submit after a push")
struct SubmitAfterPushTests {
    typealias Data = SampleReleaseData
    typealias Events = SampleInAppEventsData

    private let release = FakeReleaseServices()
    private let queue = ChangeQueue()
    private let store = SampleReleaseData.store(.prepare)
    private let app = DebugFixtures.apps.first { $0.id == DebugFixtures.AppID.lumen } ?? DebugFixtures.apps[0]
    private let claims = ProjectLinkClaimsCenter()

    /// The Mood Calendar, its card from `hours` from now.
    private static func mood(publish hours: Double) -> InAppEvent {
        var mood = Events.mood
        mood.schedules[0].publishStart = Data.today.addingTimeInterval(hours * 3600)
        return mood
    }

    /// `event` as App Store Connect has it after a push of `dates`.
    private static func moved(_ event: InAppEvent, to dates: InAppEventDates) -> InAppEvent {
        var event = event
        event.schedules = event.schedules.map { schedule in
            InAppEventSchedule(territories: schedule.territories, publishStart: dates.publishStart, eventStart: dates.eventStart, eventEnd: dates.eventEnd)
        }
        return event
    }

    private static func later(_ event: InAppEvent) throws -> InAppEventDates {
        var dates = try #require(event.dates)
        dates.publishStart = Data.today.addingTimeInterval(48 * 3600)
        return dates
    }

    private static func muchLater(_ event: InAppEvent) throws -> InAppEventDates {
        var dates = try later(event)
        dates.publishStart = Data.today.addingTimeInterval(96 * 3600)
        return dates
    }

    /// Lumen 1.4 and the Mood Calendar, with everything else ready;
    /// `asc` is App Store Connect's events, to change between reads.
    private func makeModel(
        mood: InAppEvent, transport: FakePushTransport = FakePushTransport()
    ) async -> (model: ReleaseViewModel, asc: FakeInAppEventsServices) {
        let asc = FakeInAppEventsServices([Events.winter, mood, Events.gratitude])
        var services = ReleaseDebugScenes.services(.prepare, encryption: .exempt)
        services.inAppEvents = asc
        var storePage = SampleStorePageServices()
        storePage.whatsNew = Data.whatsNew.merging([Data.missingLocale: Data.suggestedWhatsNew]) { _, new in new }
        services.storePage = storePage
        release.status = Data.status(.prepare)
        services.release = release
        let push = PushController(queue: queue, history: PushHistory(), transport: transport, now: { Data.today })
        let model = ReleaseViewModel(app: app, services: services, store: store, queue: queue, suggestions: FieldSuggestionStore(), push: push)
        model.now = { Data.today }
        model.eventsStore = InAppEventsStore()
        model.linkClaims = claims
        await model.load()
        await model.readReview(force: true)
        claims.pin(.read(folder: "/Lumen", claims: ProjectLinkClaims(schemes: ["lumen"], targets: ["Lumen"])), for: app.id)
        return (model, asc)
    }

    /// App Store Connect's card date for the dates change's conflict check.
    private static func remote(_ event: InAppEvent) throws -> [String: Foundation.Data] {
        let publish = try #require(event.schedules.first?.publishStart)
        let json = #"{"data":{"attributes":{"territorySchedules":[{"publishStart":"\#(AppStoreConnectDate.text(publish))"}]}}}"#
        return ["/v1/appEvents/\(event.id)?fields[appEvents]=territorySchedules": Foundation.Data(json.utf8)]
    }

    private static let moodItem = ReviewItem.id(.event, Events.moodID)

    private func row(_ model: ReleaseViewModel) -> ReviewItem? {
        model.reviewItems.first { $0.id == Self.moodItem }
    }

    @Test func submitPushesFirstAndSendsTheEventsAsThePushLeftThem() async throws {
        let mood = Self.mood(publish: -12)
        let transport = try FakePushTransport(remote: Self.remote(mood))
        let (model, asc) = await makeModel(mood: mood, transport: transport)
        #expect(row(model)?.problem != nil)
        let dates = try Self.later(mood)
        try queue.upsert(#require(InAppEventChangeBuilder(appID: app.id).datesChange(to: dates, of: mood, now: Data.today, source: .you)))
        // The dates waiting count: they're sent first.
        #expect(row(model)?.problem == nil)
        #expect(model.submitFacts.sentFirst?.count == 1)

        // App Store Connect has the new dates once the PATCH goes.
        asc.events = [Events.winter, Self.moved(mood, to: dates), Events.gratitude]
        #expect(await model.submit())

        #expect(transport.sent.contains { $0.method == .patch && $0.path == "/v1/appEvents/\(Events.moodID)" })
        #expect(queue.changes(for: app.id).isEmpty)
        #expect(release.plans.last?.parts.contains(ReviewItemPart(kind: .event, resourceID: Events.moodID)) == true)
    }

    /// App Store Connect still answers with the old dates right after the
    /// `PATCH`: the pushed ones stand for two minutes, then one more read.
    @Test func datesJustPushedStandWhileAppStoreConnectCatchesUp() async throws {
        let mood = Self.mood(publish: -12)
        let transport = try FakePushTransport(remote: Self.remote(mood))
        let (model, asc) = await makeModel(mood: mood, transport: transport)
        var waited: TimeInterval = 0
        model.readAgain.pause = { waited = $0 }
        let dates = try Self.later(mood)
        try queue.upsert(#require(InAppEventChangeBuilder(appID: app.id).datesChange(to: dates, of: mood, now: Data.today, source: .you)))
        #expect(await model.submit())

        #expect(release.plans.last?.parts.contains(ReviewItemPart(kind: .event, resourceID: Events.moodID)) == true)
        let read = try #require(model.events.first { $0.id == Events.moodID })
        #expect(read.dates == dates)
        #expect(!model.preflight(of: read).blocks)
        #expect(model.submitError == nil)
        // The sheet opened again reads the same: still nothing to fix.
        await model.refreshEvents()
        #expect(model.events.first { $0.id == Events.moodID }?.dates == dates)

        // Two minutes on, App Store Connect has them.
        asc.events = [Events.winter, Self.moved(mood, to: dates), Events.gratitude]
        await model.readAgain.task?.value
        #expect(waited > 115)
        #expect(model.events.first { $0.id == Events.moodID }?.dates == dates)
    }

    /// A push that fails sends nothing to App Review.
    @Test func aPushThatFailsSubmitsNothing() async throws {
        let mood = Self.mood(publish: 48)
        let transport = try FakePushTransport(failures: ["/v1/appEvents/\(Events.moodID)": AppStoreConnectError.forbidden(detail: nil)], remote: Self.remote(mood))
        let (model, _) = await makeModel(mood: mood, transport: transport)
        var dates = try #require(mood.dates)
        dates.publishStart = Data.today.addingTimeInterval(72 * 3600)
        try queue.upsert(#require(InAppEventChangeBuilder(appID: app.id).datesChange(to: dates, of: mood, now: Data.today, source: .you)))
        #expect(await !model.submit())
        #expect(release.plans.isEmpty)
        #expect(model.submitError?.summary.contains("nothing was submitted") == true)
    }

    /// What App Store Connect refused is said on its row until the event
    /// changes; opening the sheet again starts without the old error.
    @Test func aRefusalIsForgottenOnceTheEventChanged() async throws {
        let mood = Self.mood(publish: 48)
        let (model, asc) = await makeModel(mood: mood)
        release.failure = SubmissionFailure(
            step: .add(ReviewItemPart(kind: .event, resourceID: Events.moodID)), message: "No.",
            underlying: .rejected(statusCode: 409, code: nil, detail: "Supplied date must be in the future")
        )
        #expect(await !model.submit())
        #expect(model.submitError != nil)
        #expect(model.refusals.keys.contains(Self.moodItem))
        await model.readReview(force: true)
        #expect(model.refusals.keys.contains(Self.moodItem))

        asc.events = try [Events.winter, Self.moved(mood, to: Self.muchLater(mood)), Events.gratitude]
        await model.refreshEvents()
        await model.readReview(force: true)
        #expect(model.refusals.isEmpty)
        model.startSheet()
        #expect(model.submitError == nil)
    }

    @Test func aReadWhileSubmittingKeepsThePersonsChoices() async {
        let (model, _) = await makeModel(mood: Self.mood(publish: 48))
        model.options.buildID = "build-211"
        model.isSubmitting = true
        await model.load()
        #expect(model.options.buildID == "build-211")
        model.isSubmitting = false
        await model.load()
        #expect(model.options.buildID == "build-212")
    }
}
#endif
