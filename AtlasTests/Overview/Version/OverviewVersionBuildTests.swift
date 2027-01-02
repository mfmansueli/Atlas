//
//  OverviewVersionBuildTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The version card while no build is ready: none was sent, Apple isn't
/// done with it, or Apple refused it.
@Suite("Overview · version card, builds")
struct OverviewVersionBuildTests {
    private typealias Support = OverviewTestSupport

    private func content(_ upload: BuildUpload?, blockers: [SubmissionBlocker] = [.build(isOneReady: false)]) -> OverviewVersionContent {
        Support.content {
            $0.blockers = blockers
            $0.unfinishedBuild = upload
        }
    }

    private func upload(_ state: BuildUpload.State, errors: [BuildUploadReason] = []) -> BuildUpload {
        BuildUpload(id: "u214", number: "214", uploaded: Support.now.addingTimeInterval(-300), state: state, errors: errors)
    }

    @Test func aRefusedBuildAsksForANewOneAndSaysWhy() throws {
        let content = content(upload(.failed, errors: [BuildUploadReason(code: "90683", description: "Missing purpose string.")]))
        #expect(content.title == "Upload a new build for 1.2.2")
        #expect(content.buttons.map(\.action) == [.openXcode])
        #expect(content.groups.first?.title == "Apple needs this")
        let row = try #require(content.groups.first?.rows.first)
        #expect(row.id == "refusedBuild")
        #expect(row.title == "Apple couldn’t process build 214")
        #expect(row.line?.hasPrefix("Uploaded today at") == true)
        #expect(row.detail?.next == "Fix what Apple says in Details, then upload a new build.")
        #expect(row.detail?.details == "90683 · Missing purpose string.")
        #expect(!row.accessibilityText.contains("90683"), "Apple's code is only in Details")
    }

    @Test func aRefusalWithoutAReasonSaysThat() throws {
        let row = try #require(content(upload(.failed)).groups.first?.rows.first)
        #expect(row.detail?.details == nil)
        #expect(row.detail?.next == "Apple gave no reason. Upload a new build from Xcode.")
    }

    /// Nothing to do, and no progress: Apple doesn't say how far it is.
    @Test func aBuildAppleIsProcessingIsNamed() {
        let content = content(upload(.processing))
        #expect(content.title == "Apple is processing build 214")
        #expect(content.sentence == "Apple doesn’t say how long it takes. Refresh to check again.")
        #expect(content.buttons.isEmpty)
        #expect(content.groups.isEmpty)
    }

    @Test func anUploadThatIsntAllThereAsksToFinishIt() {
        let content = content(upload(.awaitingUpload))
        #expect(content.title == "Finish uploading build 214")
        #expect(content.buttons.map(\.action) == [.openXcode])
    }

    @Test func withoutAnyUploadNothingChanges() {
        let content = content(nil)
        #expect(content.title == "Upload a build to start 1.2.2")
        #expect(content.groups.isEmpty)
    }

    /// Another build is ready: the refused one doesn't stop the version.
    @Test func aRefusedBuildBesideAReadyOneIsntOnTheCard() {
        let content = content(upload(.failed), blockers: [])
        #expect(content.title == "1.2.2 is ready to submit")
        #expect(content.groups.isEmpty)
    }
}
