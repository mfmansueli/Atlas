//
//  AnalyticsStoreRequestsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The report requests at Apple: only Atlas's own are removed, and days
/// Apple's daily files no longer have are asked for as a snapshot.
@MainActor
@Suite("Analytics · the requests Atlas made")
struct AnalyticsStoreRequestsTests {
    private typealias Data = AnalyticsTestData

    private let app = AnalyticsTestData.appID
    private let today = AnalyticsTestData.through.adding(2).date.addingTimeInterval(9 * 3600)

    private func store(newest back: Int? = nil, record: AnalyticsAppRecord? = nil) -> AnalyticsStore {
        let store = AnalyticsStore()
        store.now = { today }
        var archive = EngagementArchive()
        if let back {
            archive.apply([EngagementBatch(
                instanceID: "old", kind: .engagement, isDetailed: false, processing: Data.through.adding(-back), facts: [Data.fact(back: back, impressions: 10)]
            )])
        }
        store.load(appID: app, record: record ?? AnalyticsAppRecord(), archive: archive)
        return store
    }

    @Test func stoppingRemovesOnlyAtlassRequests() async {
        let store = store()
        let services = FakeAnalyticsServices()
        services.made = ["ongoing", "snapshot"]
        await store.ask(for: app, services: services)
        #expect(await store.stop(for: app, services: services) == nil)
        #expect(services.stoppedRequests == [["ongoing", "snapshot"]])
        #expect(store.setup(for: app) == .off)
    }

    @Test func aRequestMadeElsewhereStaysAtAppleAndIsntReadAgain() async {
        let store = store()
        let services = FakeAnalyticsServices()
        await store.refresh(app, services: services)
        #expect(store.record(for: app).madeRequestIDs == [])
        #expect(await store.stop(for: app, services: services) == nil)
        #expect(services.stopped.isEmpty)
        await store.refresh(app, services: services)
        #expect(store.setup(for: app) == .off, "stopped until the person asks again")
        await store.ask(for: app, services: services)
        #expect(store.record(for: app).stoppedReading == nil)
    }

    @Test func requestsFromBeforeAtlasKeptThemAreAllRemoved() async {
        let store = store(record: AnalyticsAppRecord(askedOn: today))
        let services = FakeAnalyticsServices()
        _ = await store.stop(for: app, services: services)
        #expect(services.stoppedRequests == [nil])
    }

    @Test func overThirtyFiveDaysAwayAsksForAnotherSnapshot() async {
        let record = AnalyticsAppRecord(askedOn: today, madeRequestIDs: ["ongoing"])
        let store = store(newest: 40, record: record)
        let services = FakeAnalyticsServices()
        await store.refresh(app, services: services)
        #expect(services.snapshotAsks == 1)
        #expect(store.record(for: app).wantsSnapshot == true, "refused: Apple takes one a month")
        services.snapshot = "second"
        await store.refresh(app, services: services)
        #expect(store.record(for: app).wantsSnapshot == nil)
        #expect(store.record(for: app).madeRequestIDs == ["ongoing", "second"])
    }

    @Test func aFewDaysAwayNeedNoSnapshot() async {
        let store = store(newest: 20, record: AnalyticsAppRecord(askedOn: today, madeRequestIDs: ["ongoing"]))
        let services = FakeAnalyticsServices()
        await store.refresh(app, services: services)
        #expect(services.snapshotAsks == 0)
    }

    @Test func weeklyAndMonthlyFilesAreLookedForOnceTheyreDue() async {
        let store = store(record: AnalyticsAppRecord(askedOn: today, madeRequestIDs: ["ongoing"]))
        let services = FakeAnalyticsServices()
        services.periods.batches = [PeriodBatch.engagement(
            "m1", kind: .engagement, granularity: .monthly, processing: Data.through, facts: [Data.fact(back: 39, views: 12)]
        )]
        await store.refresh(app, services: services)
        await store.refresh(app, services: services)
        #expect(services.periodLooks == [[.weekly, .monthly]], "not twice on one day")
        #expect(store.periods(for: app).newest(.monthly)?.pageFacts.first?.pageViews == 12)
        #expect(store.archive(for: app).isEmpty, "never among the days")
    }
}
