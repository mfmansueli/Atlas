//
//  BuildTriesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which upload became which build, and which one still says something:
/// the newest, or one Apple isn't done with.
@Suite("Build uploads · with the builds")
struct BuildTriesTests {
    private typealias Fix = BuildUploadFixtures

    @Test func anUploadGoesWithTheBuildAppleLinksItTo() {
        let tries = BuildTries(
            builds: [Fix.build("212")], uploads: [Fix.upload("212", .failed, minutesAgo: 90, id: "first"), Fix.upload("212", .complete, buildID: "b212")]
        )
        #expect(tries.upload(of: tries.builds[0])?.buildID == "b212")
        #expect(tries.withoutBuild.isEmpty)
        #expect(tries.latestUnfinished == nil)
    }

    @Test func withoutALinkTheNumberTells() {
        let tries = BuildTries(builds: [Fix.build("213", .processing)], uploads: [Fix.upload("213", .processing)])
        #expect(tries.upload(of: tries.builds[0])?.id == "u213")
        #expect(tries.withoutBuild.isEmpty, "the build has its own row")
    }

    @Test func theNewestOneAppleRefusedSaysSo() {
        let tries = BuildTries(
            builds: [Fix.build("212", minutesAgo: 60)], uploads: [Fix.upload("214", .failed, minutesAgo: 5), Fix.upload("212", .complete, buildID: "b212")]
        )
        #expect(tries.withoutBuild.map(\.number) == ["214"])
        #expect(tries.latestUnfinished?.state == .failed)
    }

    @Test func oneRefusedBeforeABuildThatArrivedIsOver() {
        let tries = BuildTries(
            builds: [Fix.build("215", minutesAgo: 5)], uploads: [Fix.upload("215", .complete, minutesAgo: 5), Fix.upload("214", .failed, minutesAgo: 30)]
        )
        #expect(tries.withoutBuild.isEmpty)
        #expect(tries.latestUnfinished == nil)
    }

    /// A newer try is with Apple: why the one before was refused no longer
    /// matters.
    @Test func oneRefusedBeforeATryThatsStillGoingIsOver() {
        let tries = BuildTries(builds: [], uploads: [Fix.upload("214", .failed, minutesAgo: 30), Fix.upload("215", .processing, minutesAgo: 5)])
        #expect(tries.withoutBuild.map(\.number) == ["215"])
        #expect(tries.latestUnfinished?.state == .processing)
    }

    @Test func oneStillWithAppleStaysUnderARefusedOne() {
        let tries = BuildTries(builds: [], uploads: [Fix.upload("214", .failed, minutesAgo: 5), Fix.upload("213", .processing, minutesAgo: 20)])
        #expect(tries.withoutBuild.map(\.number) == ["214", "213"])
    }

    /// The number was already used by a build that's fine.
    @Test func aSecondTryWithTheSameNumberIsntTheBuild() {
        let tries = BuildTries(builds: [Fix.build("212", minutesAgo: 60)], uploads: [Fix.upload("212", .failed, minutesAgo: 5)])
        #expect(tries.upload(of: tries.builds[0]) == nil)
        #expect(tries.withoutBuild.map(\.number) == ["212"])
    }

    /// Abandoned before the whole file was there: Apple lists it in any
    /// place, since it has no upload date.
    @Test func anUploadThatNeverEndedDoesntHideANewerOne() {
        let tries = BuildTries(builds: [], uploads: [Fix.upload("210", .awaitingUpload, minutesAgo: 5000), Fix.upload("214", .failed, minutesAgo: 5)])
        #expect(tries.withoutBuild.map(\.number) == ["214"])
    }

    @Test func aBuildAloneTellsWhenTheUploadsCantBeRead() throws {
        let processing = try #require(BuildTries(builds: [Fix.build("213", .processing)], uploads: []).latestUnfinished)
        #expect(processing.state == .processing)
        #expect(processing.number == "213")
        #expect(processing.uploaded == Fix.ago(60))
        let refused = try #require(BuildTries(builds: [Fix.build("213", .invalid)], uploads: []).latestUnfinished)
        #expect(refused.state == .failed)
        #expect(refused.errors.isEmpty)
        #expect(BuildTries(builds: [], uploads: []).latestUnfinished == nil)
    }

    @Test func aRefusedBuildHasItsUploadsReasons() {
        let tries = BuildTries(
            builds: [Fix.build("213", .invalid)], uploads: [Fix.upload("213", .failed, errors: [Fix.largeIcon], buildID: "b213")]
        )
        #expect(tries.latestUnfinished?.errors == [Fix.largeIcon])
        #expect(tries.withoutBuild.isEmpty)
    }
}
