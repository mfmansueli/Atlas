//
//  StorePageLockedVersionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A next version that can't change now (with App Review, or approved and
/// not out yet): the Store Page explains it instead of offering a new one.
@MainActor
@Suite("Store Page locked version")
struct StorePageLockedVersionTests {
    private let queue = ChangeQueue()

    /// The live 1.9 open, with 2.0 in `state`.
    private func content(_ state: ListingVersionState, platform: String = "IOS") -> StorePageContent {
        var content = StorePageContentFixtures.live
        let next = StorePageVersion(id: "v2", listingVersion: ListingVersion("2.0", state: state), platform: platform)
        content.versions = [next, StorePageContentFixtures.liveVersion]
        return content
    }

    private func makeModel(_ content: StorePageContent) async -> StorePageViewModel {
        let model = StorePageViewModel(app: StorePageContentFixtures.app, services: FakeStorePageServices(contents: [content]), queue: queue)
        await model.load()
        return model
    }

    @Test(arguments: [ListingVersionState.waitingForReview, .inReview, .pendingDeveloperRelease])
    func aVersionOnItsWayIsExplained(state: ListingVersionState) async {
        let model = await makeModel(content(state))
        #expect(model.showsNoVersionPage)
        #expect(model.lockedVersion?.versionString == "2.0")
        // App Store Connect takes one version at a time.
        #expect(!model.canCreateVersion)
    }

    @Test func withoutOneANewVersionIsOffered() async {
        let model = await makeModel(StorePageContentFixtures.liveOnly)
        #expect(model.lockedVersion == nil)
        #expect(model.canCreateVersion)
    }

    @Test func anEditableOrAnotherPlatformsVersionLocksNothing() {
        #expect(content(.developerRejected).lockedVersion == nil)
        #expect(content(.inReview, platform: "MAC_OS").lockedVersion == nil)
    }

    @Test func onlyWithAppReviewCanItBeTakenBack() {
        #expect(ListingVersionState.waitingForReview.isWithAppReview)
        #expect(ListingVersionState.inReview.isWithAppReview)
        #expect(!ListingVersionState.pendingDeveloperRelease.isWithAppReview)
        #expect(!ListingVersionState.prepareForSubmission.isWithAppReview)
    }

    /// Screenshots get the same version, for their banner.
    @Test func screenshotsKnowTheLockedVersion() {
        #expect(ScreenshotsContext(content: content(.inReview)).lockedVersion?.versionString == "2.0")
        #expect(ScreenshotsContext(content: StorePageContentFixtures.liveOnly).lockedVersion == nil)
    }
}
