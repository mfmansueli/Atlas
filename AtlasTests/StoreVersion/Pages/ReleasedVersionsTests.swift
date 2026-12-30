//
//  ReleasedVersionsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Analytics and Stability put the version on the App Store against the
/// one before it: nothing about the next one until people have it.
@MainActor
@Suite("Versions people have")
struct ReleasedVersionsTests {
    private typealias Fixtures = StoreVersionFixtures
    private typealias Rows = ReportsTestData

    private let queue = ChangeQueue()

    /// 1.2, 1.3 and 1.4 in the reports for 20 days: people run 1.4 on
    /// TestFlight, and it crashes.
    private var archive: ReportsArchive {
        var sessions: [ReportFact] = []
        var crashes: [ReportFact] = []
        for back in 0..<20 {
            for (version, count) in [("1.2", 2), ("1.3", 2), ("1.4", 9)] {
                sessions.append(Rows.sessions(back, version: version, sessions: 1000, devices: 300))
                crashes.append(Rows.crashes(back, version: version, count: count))
            }
        }
        return Rows.archive([.sessions: sessions, .crashes: crashes])
    }

    @Test func theNextVersionIsntOut() {
        let released = Fixtures.store([Fixtures.version("1.4", .inReview), Fixtures.live], queue: queue).released(for: Fixtures.appID)
        #expect(released.live == ["1.3"])
        #expect(released.next == ["1.4"])
        #expect(released.isOut("1.3"))
        #expect(released.isOut("1.2"))
        #expect(!released.isOut("1.4"))
        // Another TestFlight version App Store Connect doesn't list.
        #expect(!released.isOut("1.5"))
    }

    @Test func aVersionRollingOutIsOut() {
        let released = Fixtures.store([Fixtures.version("1.4", .readyForDistribution)], queue: queue).released(for: Fixtures.appID)
        #expect(released.isOut("1.4"))
        #expect(released.isOut("1.3"))
    }

    @Test func withoutAnythingReadEveryVersionCounts() {
        #expect(ReleasedVersions().isOut("1.4"))
        #expect(StoreVersionStore(queue: queue).released(for: "other") == ReleasedVersions())
        #expect(!ReleasedVersions(next: ["1.0"]).isOut("1.0"))
    }

    @Test func stabilityComparesTheOneThatsOutWithTheOneBefore() throws {
        var archive = archive
        archive.released = ReleasedVersions(live: ["1.3"], next: ["1.4"])
        let report = try #require(StabilityReport.make(archive, now: Rows.last))
        #expect(report.latest.version == "1.3")
        #expect(report.previous?.version == "1.2")
        #expect(!report.isWorse)

        archive.released = ReleasedVersions(live: ["1.4"])
        let out = try #require(StabilityReport.make(archive, now: Rows.last))
        #expect(out.latest.version == "1.4")
        #expect(out.previous?.version == "1.3")
        #expect(out.isWorse)
    }

    @Test func crashesSoFarAreTheOneThatsOuts() {
        var archive = archive
        archive.released = ReleasedVersions(live: ["1.3"], next: ["1.4"])
        let soFar = CrashesSoFar.make(AnalyticsDataset(appID: AnalyticsTestData.appID, appName: "Lumen Journal", reports: archive))
        #expect(soFar.newest == "1.3")
        #expect(soFar.previous == "1.2")
    }

    /// Which versions are out is read again each launch, never kept with
    /// the reports.
    @Test func itsNotSavedWithTheReports() throws {
        var archive = archive
        archive.released = ReleasedVersions(live: ["1.3"])
        let read = try JSONDecoder().decode(ReportsArchive.self, from: JSONEncoder().encode(archive))
        #expect(read.released == ReleasedVersions())
        #expect(read.records(.sessions).count == archive.records(.sessions).count)
    }

    @Test func analyticsFollowsTheVersionsEveryPageShows() {
        let versions = Fixtures.store([Fixtures.version("1.4", .inReview), Fixtures.live], queue: queue)
        let store = AnalyticsStore()
        store.follow(versions)
        #expect(store.releasedVersions(Fixtures.appID) == ReleasedVersions(live: ["1.3"], next: ["1.4"]))
        versions.note(versions: [Fixtures.version("1.4", .readyForDistribution)], for: Fixtures.appID)
        #expect(store.releasedVersions(Fixtures.appID).live == ["1.4"])
    }
}
