//
//  SentVersionBarContentTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The bar over Screenshots and General once they went to Apple with the
/// version: where it is, what can change, and what waits.
@MainActor
@Suite("Bar over a page sent with the version")
struct SentVersionBarContentTests {
    private typealias Fixtures = StoreVersionFixtures

    @Test(arguments: [ListingVersionState.prepareForSubmission, .rejected, .developerRejected, .metadataRejected, .invalidBinary])
    func thereIsNoneWhileThePagesCanChange(state: ListingVersionState) {
        #expect(SentVersionBarContent(Fixtures.context(state), page: .screenshots) == nil)
        #expect(SentVersionBarContent(Fixtures.context(state), page: .general) == nil)
    }

    @Test func thereIsNoneWithoutAVersionOnItsWay() {
        #expect(SentVersionBarContent(Fixtures.liveOnly(), page: .screenshots) == nil)
        #expect(SentVersionBarContent(Fixtures.liveOnly(isStarted: true), page: .general) == nil)
    }

    @Test func inReviewItSaysWhatWaitsAndHowToChangeIt() throws {
        let screenshots = try #require(SentVersionBarContent(Fixtures.context(.inReview), page: .screenshots, waiting: 10))
        #expect(screenshots.title == "Apple is reviewing 1.4")
        #expect(screenshots.text == "These are the screenshots you sent. To change one, cancel the submission first. 10 suggestions wait until then.")
        #expect(screenshots.tone == .withApple)
        #expect(screenshots.action == .release)

        let general = try #require(SentVersionBarContent(Fixtures.context(.inReview), page: .general, waiting: 1))
        #expect(general.text == "Only Copyright can change now. To change the rest, cancel the submission first. 1 suggestion waits until then.")
        #expect(general.action == .release)
    }

    @Test func waitingForAppleHasItsOwnTitle() throws {
        let content = try #require(SentVersionBarContent(Fixtures.context(.waitingForReview), page: .screenshots))
        #expect(content.title == "1.4 is waiting for Apple")
        #expect(content.text == "These are the screenshots you sent. To change one, cancel the submission first.")
        #expect(content.action == .release)
    }

    @Test func approvedAndThePersonsToReleaseOffersIt() throws {
        let content = try #require(SentVersionBarContent(Fixtures.context(.pendingDeveloperRelease), page: .screenshots))
        #expect(content.title == "Apple approved 1.4")
        #expect(content.text == "It isn’t out yet. These screenshots go out when you release it.")
        #expect(content.tone == .write)
        #expect(content.action == .release)
    }

    @Test(arguments: [ListingVersionState.pendingAppleRelease, .processingForDistribution])
    func approvedAndApplesToReleaseHasNothingToClick(state: ListingVersionState) throws {
        let content = try #require(SentVersionBarContent(Fixtures.context(state), page: .general))
        #expect(content.title == "Apple approved 1.4")
        #expect(content.text == "It isn’t out yet. Apple puts this on the App Store with it. Only Copyright can change now.")
        #expect(content.action == .none)
        let screenshots = try #require(SentVersionBarContent(Fixtures.context(state), page: .screenshots))
        #expect(screenshots.text == "It isn’t out yet. Apple puts these screenshots on the App Store with it.")
    }

    /// Accepted isn't approved, and isn't called that. See Why is on every
    /// page.
    @Test func acceptedSaysWhyItIsntOut() throws {
        let content = try #require(SentVersionBarContent(Fixtures.context(.accepted), page: .screenshots))
        #expect(content.title == "Apple accepted 1.4")
        #expect(content.text == "It isn’t out yet. Something else you sent needs a change before these screenshots go out.")
        #expect(content.action == .seeWhy)
        let general = try #require(SentVersionBarContent(Fixtures.context(.accepted), page: .general))
        #expect(general.text == "It isn’t out yet. Something else you sent needs a change before this goes out. Only Copyright can change now.")
        #expect(general.action == .seeWhy)
    }

    /// Until Apple answers, the Store Page, Screenshots and General open
    /// with the same words.
    @Test(arguments: [ListingVersionState.accepted, .pendingAppleRelease, .pendingDeveloperRelease])
    func everyPageOpensWithTheSameSentence(state: ListingVersionState) throws {
        let context = Fixtures.context(state)
        let texts = try [
            StorePageBarContent(context, tab: .next).text,
            #require(SentVersionBarContent(context, page: .screenshots)).text,
            #require(SentVersionBarContent(context, page: .general)).text,
        ]
        #expect(texts.allSatisfy { $0.hasPrefix("It isn’t out yet. ") }, "\(texts)")
    }

    /// Screenshots made since are counted: they aren't lost.
    @Test func newScreenshotsWaitToo() throws {
        let content = try #require(SentVersionBarContent(Fixtures.context(.inReview), page: .screenshots, waiting: 3, shots: 15))
        #expect(content.text.hasSuffix("cancel the submission first. 3 suggestions and 15 new screenshots wait until then."))
    }

    /// Ready for Review takes texts, not images; Atlas can't take the
    /// version out of the draft submission.
    @Test func inADraftSubmissionOnlyScreenshotsAreLocked() throws {
        let content = try #require(SentVersionBarContent(Fixtures.context(.readyForReview), page: .screenshots))
        #expect(content.title == "1.4 is in a draft submission")
        #expect(content.text == "Apple takes no screenshots for it now. Remove 1.4 from the draft submission first.")
        #expect(content.action == .openAppStoreConnect)
        #expect(SentVersionBarContent(Fixtures.context(.readyForReview), page: .general) == nil)
    }
}
