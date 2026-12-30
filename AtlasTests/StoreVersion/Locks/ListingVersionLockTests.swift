//
//  ListingVersionLockTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Why the next version's texts and screenshots can't change, and what the
/// person can do: the same words in the menus and for an assistant.
@MainActor
@Suite("Why a version is locked")
struct ListingVersionLockTests {
    private typealias Fixtures = StoreVersionFixtures

    @Test(arguments: [ListingVersionState.prepareForSubmission, .readyForReview, .rejected, .developerRejected])
    func aVersionThatCanChangeHasNoReason(state: ListingVersionState) {
        #expect(ListingVersion("1.4", state: state).lockReason == nil)
        #expect(Fixtures.context(state).lockReason == nil)
    }

    @Test(arguments: [
        (ListingVersionState.waitingForReview, "Apple has version 1.4. To change it, cancel the submission first."),
        (.inReview, "Apple has version 1.4. To change it, cancel the submission first."),
        (.pendingDeveloperRelease, "Apple approved 1.4. Release it first; changes go in the version after it."),
        (.pendingAppleRelease, "Apple approved 1.4. Changes go in the version after it, once it’s out."),
    ])
    func aVersionWithAppleSaysWhatToDo(state: ListingVersionState, reason: String) {
        #expect(ListingVersion("1.4", state: state).lockReason == reason)
        #expect(Fixtures.context(state).lockReason == reason)
        #expect(reason.count <= 110)
    }

    /// Nothing started, or started here: suggestions go to the next one.
    @Test func withoutOneAtAppleNothingIsLocked() {
        #expect(Fixtures.liveOnly().lockReason == nil)
        #expect(Fixtures.liveOnly(isStarted: true).lockReason == nil)
        #expect(ListingVersion("1.3", state: .readyForDistribution).lockReason == "1.3 is on the App Store, where only its Promotional Text changes.")
    }
}
