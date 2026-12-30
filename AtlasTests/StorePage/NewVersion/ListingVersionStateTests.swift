//
//  ListingVersionStateTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// App Store Connect's version states: which versions are listed, which
/// can change, and which can be taken back from review.
@Suite("Listing version states")
struct ListingVersionStateTests {
    @Test func onlyWithAppReviewCanItBeTakenBack() {
        #expect(ListingVersionState.waitingForReview.isWithAppReview)
        #expect(ListingVersionState.inReview.isWithAppReview)
        #expect(!ListingVersionState.pendingDeveloperRelease.isWithAppReview)
        #expect(!ListingVersionState.prepareForSubmission.isWithAppReview)
        #expect(!ListingVersionState.unknown.isWithAppReview)
    }

    @Test(arguments: ["REPLACED_WITH_NEW_VERSION", "REMOVED_FROM_SALE", "DEVELOPER_REMOVED_FROM_SALE", nil])
    func versionsThatAreGoneArentListed(apiValue: String?) {
        #expect(ListingVersionState(listed: apiValue) == nil)
    }

    /// A state Apple adds is shown, to read, instead of leaving the version
    /// out.
    @Test func aNewStateIsListedToRead() throws {
        let state = try #require(ListingVersionState(listed: "SOMETHING_NEW"))
        #expect(state == .unknown)
        #expect(!state.isEditable)
        #expect(!state.takesScreenshots)
        #expect(!state.isLive)
        #expect(state.title == "With Apple")
    }

    @Test func olderNamesAreKnown() {
        #expect(ListingVersionState(apiValue: "READY_FOR_SALE") == .readyForDistribution)
        #expect(ListingVersionState(apiValue: "PROCESSING_FOR_APP_STORE") == .processingForDistribution)
    }

    @Test func anInvalidBuildLeavesTheTextsEditable() {
        #expect(ListingVersionState.invalidBinary.isEditable)
        #expect(ListingVersionState.invalidBinary.takesScreenshots)
        #expect(ListingVersionState.readyForReview.isEditable)
        #expect(!ListingVersionState.readyForReview.takesScreenshots)
    }

    /// Screenshots' banner names the version Apple has, on its platform.
    @Test func screenshotsKnowTheLockedVersion() {
        func context(_ state: ListingVersionState, platform: String = "IOS") -> ScreenshotsContext {
            var content = StorePageContentFixtures.live
            content.versions = [
                StorePageVersion(id: "v2", listingVersion: ListingVersion("2.0", state: state), platform: platform), StorePageContentFixtures.liveVersion,
            ]
            return ScreenshotsContext(content: content)
        }
        #expect(context(.inReview).lockedVersion?.versionString == "2.0")
        #expect(context(.developerRejected).lockedVersion == nil)
        #expect(context(.inReview, platform: "MAC_OS").lockedVersion == nil)
    }
}
