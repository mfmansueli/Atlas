//
//  SubmitBuildRowTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// "Build for 1.4": what can go first, then what can't and why, with the
/// uploads Apple made no build of.
@Suite("Submit · build rows")
struct SubmitBuildRowTests {
    private typealias Fix = BuildUploadFixtures

    private func rows(_ builds: [ReleaseBuild], _ uploads: [BuildUpload]) -> [SubmitBuildRow] {
        SubmitBuildRow.rows(BuildTries(builds: builds, uploads: uploads), version: "1.4", now: Fix.now)
    }

    @Test func aRefusedUploadIsListedWithApplesWordsInDetails() {
        let rows = rows(
            [Fix.build("213", .processing, minutesAgo: 12), Fix.build("212", minutesAgo: 600)],
            [Fix.upload("214", .failed, minutesAgo: 5, errors: [Fix.missingPurpose]), Fix.upload("213", .processing, minutesAgo: 12, buildID: "b213")]
        )
        #expect(rows.map(\.title) == ["1.4 (212)", "1.4 (214)", "1.4 (213)"])
        #expect(rows.map(\.canBeChosen) == [true, false, false])
        #expect(rows.map(\.identifier) == ["submit.build.212", "submit.upload.214", "submit.build.213"])
        let refused = rows[1]
        #expect(refused.buildID == nil)
        #expect(refused.detail.hasSuffix("Apple couldn’t process it"))
        #expect(refused.detail.hasPrefix("Uploaded "))
        #expect(refused.details == "90683 · Missing purpose string in Info.plist.")
        #expect(rows[2].detail.hasSuffix("Apple is still processing it"))
        #expect(rows[2].details == nil)
    }

    @Test func aBuildThatWentThroughSaysItsWarnings() {
        let rows = rows([Fix.build("212")], [Fix.upload("212", .complete, warnings: [Fix.largeIcon], buildID: "b212")])
        #expect(rows.count == 1)
        #expect(rows[0].canBeChosen)
        #expect(rows[0].detail.hasSuffix(" · 1 warning from Apple"))
        #expect(rows[0].details == "Warning: 90717 · Invalid large app icon.")
    }

    @Test func aRefusedBuildHasOneRow() {
        let rows = rows([Fix.build("213", .invalid)], [Fix.upload("213", .failed, buildID: "b213")])
        #expect(rows.map(\.identifier) == ["submit.build.213"])
        #expect(rows[0].detail.hasSuffix("Apple couldn’t process it and gave no reason"))
    }

    @Test func anUploadThatIsntAllThereHasNoUploadDate() {
        let rows = rows([], [Fix.upload("213", .awaitingUpload)])
        #expect(rows.map(\.detail) == ["Apple doesn’t have all of it yet"])
    }

    @Test func withoutTheUploadsTheBuildsReadAsBefore() {
        let rows = rows([Fix.build("213", .processing), Fix.build("212")], [])
        #expect(rows.map(\.title) == ["1.4 (212)", "1.4 (213)"])
        #expect(rows.allSatisfy { $0.details == nil })
    }
}
