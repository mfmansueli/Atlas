//
//  ReviewRiskFollowerTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// One place in the window notices what puts a report out of date, for
/// the open app in every section and for the others when it costs nothing.
@MainActor
@Suite("App Review risks · the window's follower", .timeLimit(.minutes(2)))
struct ReviewRiskFollowerTests {
    private let fixtures = ReviewRiskFollowingFixtures()
    private let other = StoreApp(id: "app2", name: "Tally", bundleID: "dev.example.tally", sku: "TALLY", primaryLocale: "en-US")

    private var center: ReviewRiskCenter { fixtures.center }

    /// A follower of a window with both apps, Lumen Journal open.
    private func follower() async -> ReviewRiskFollower {
        let library = AppListViewModel(services: FakeAppListServices(apps: [fixtures.app, other]), selectedAppID: fixtures.app.id)
        await library.load()
        let follower = ReviewRiskFollower(center: center)
        follower.window = ReviewRiskFollower.Window(
            library: library, navigator: WorkspaceNavigator(),
            push: PushController(queue: fixtures.changes, history: PushHistory(), transport: FakePushTransport()), loader: fixtures.loader
        )
        return follower
    }

    private func moment(_ changes: [PendingChange] = [], open: StoreApp? = nil, refreshes: Int = 0, isPushing: Bool = false) -> ReviewRiskFollower.Moment {
        ReviewRiskFollower.Moment(changes: changes, appID: (open ?? fixtures.app).id, refreshCount: refreshes, isPushing: isPushing)
    }

    @Test func aChangeOfTheOpenAppIsFollowed() async throws {
        let follower = await follower()
        await fixtures.check()
        follower.react(to: moment())
        #expect(center.checking.isEmpty, "the report is from now")
        let change = try fixtures.whatsNew()
        fixtures.changes.upsert(change)
        follower.react(to: moment([change]))
        #expect(center.checking == [fixtures.app.id])
        try await fixtures.finish()
        #expect(!fixtures.saysGermanIsEmpty)
    }

    /// Changed, then quit before it settled.
    @Test func aReportFromBeforeAChangeIsMadeAgainOnOpening() async throws {
        let follower = await follower()
        await fixtures.check()
        let change = try fixtures.whatsNew()
        fixtures.changes.upsert(change)
        follower.react(to: moment([change]))
        #expect(center.checking == [fixtures.app.id])
        try await fixtures.finish()
        #expect(!fixtures.saysGermanIsEmpty)
    }

    @Test func aPushCountsOnceItEnds() async throws {
        let follower = await follower()
        let change = try fixtures.whatsNew()
        fixtures.changes.upsert(change)
        await fixtures.check()
        follower.react(to: moment([change]))
        let reads = fixtures.startedReads

        fixtures.time += 60
        follower.react(to: moment([change], isPushing: true))
        fixtures.changes.remove(pushed: change.id)
        fixtures.pushGerman()
        follower.react(to: moment(isPushing: true))
        #expect(center.checking.isEmpty)
        follower.react(to: moment())
        // Refresh comes right after.
        follower.react(to: moment(refreshes: 1))
        try await fixtures.finish()
        #expect(!fixtures.saysGermanIsEmpty)
        #expect(fixtures.startedReads == reads + 1, "what was read before the push no longer counts")
    }

    @Test func refreshReadsTheOpenAppAgainOnce() async throws {
        let follower = await follower()
        await fixtures.check()
        follower.react(to: moment())
        fixtures.time += 60
        follower.react(to: moment(refreshes: 1))
        try await fixtures.finish()
        #expect(fixtures.startedReads == 2)
        follower.react(to: moment(refreshes: 1))
        #expect(center.checking.isEmpty)
    }

    @Test func anotherAppIsReadWhenItsOpened() async throws {
        let follower = await follower()
        await fixtures.check()
        center.load(
            ReviewRiskReport(appID: other.id, appName: other.name, checkedAt: fixtures.time, risks: [], notChecked: []), for: other.id
        )
        follower.react(to: moment())
        let requests = fixtures.requests
        let change = try fixtures.change(.keywords, in: .german, to: "tagebuch", appID: other.id)
        fixtures.changes.upsert(change)
        follower.react(to: moment([change]))
        #expect(center.checking.isEmpty)
        #expect(fixtures.requests == requests)

        follower.react(to: moment([change], open: other))
        #expect(center.checking == [other.id])
        try await fixtures.finish(other.id)
        #expect(fixtures.startedReads == 2)
    }

    @Test func aComplianceAnswerIsFollowed() async throws {
        let follower = await follower()
        let window = try #require(follower.window)
        await fixtures.check()
        follower.react(to: window.moment)
        let store = fixtures.services.appInformation.notes
        var notes = store.notes(for: fixtures.app.id)
        notes.compliance.needsSecurityAssessment = false
        store.setNotes(notes, for: fixtures.app.id)
        fixtures.time += 60
        follower.react(to: window.moment)
        #expect(center.checking == [fixtures.app.id])
        try await fixtures.finish()
        #expect(fixtures.report?.updatedAt == fixtures.time)
        #expect(fixtures.startedReads == 1)
    }

    @Test func theOverviewOnlyChecksWhatIsOld() async {
        let follower = await follower()
        await follower.checkIfOld(fixtures.app)
        #expect(fixtures.startedReads == 1, "never checked")
        fixtures.time += ReviewRiskFollower.maximumAge - 1
        await follower.checkIfOld(fixtures.app)
        #expect(fixtures.startedReads == 1)
        fixtures.time += 1
        await follower.checkIfOld(fixtures.app)
        #expect(fixtures.startedReads == 2)
    }
}
#endif
