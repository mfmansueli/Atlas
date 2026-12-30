//
//  StoreVersionWordsTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The words and colours every page uses for a version Apple has, or
/// answered about.
@MainActor
@Suite("Store version words")
struct StoreVersionWordsTests {
    private typealias Fixtures = StoreVersionFixtures

    @Test(arguments: [
        (ListingVersionState.waitingForReview, "1.4 is waiting for Apple", VersionBarTone.withApple),
        (.inReview, "Apple is reviewing 1.4", .withApple),
        (.pendingDeveloperRelease, "Apple approved 1.4", .write),
        (.pendingAppleRelease, "Apple approved 1.4", .withApple),
        (.processingForDistribution, "Apple approved 1.4", .withApple),
        (.rejected, "Apple rejected 1.4", .withApple),
        (.metadataRejected, "Apple rejected 1.4", .withApple),
    ])
    func eachAnswerHasItsTitleAndColour(state: ListingVersionState, title: String, tone: VersionBarTone) {
        let context = Fixtures.context(state)
        #expect(context.answerTitle == title)
        #expect(context.answerTone == tone)
        #expect(!context.isAccepted)
    }

    /// Accepted is Apple's word for a version whose submission still has
    /// something to change: never "approved".
    @Test func acceptedIsntApproved() {
        let context = Fixtures.context(.accepted)
        #expect(context.isAccepted)
        #expect(context.answerTitle == "Apple accepted 1.4")
        #expect(context.answerTone == .withApple)
    }

    /// The end of the bar's sentence, on every page.
    @Test func whatWaitsIsCounted() {
        #expect(StoreVersionContext.waitingText(0) == nil)
        #expect(StoreVersionContext.waitingText(1) == "1 suggestion waits until then.")
        #expect(StoreVersionContext.waitingText(10) == "10 suggestions wait until then.")
        #expect(StoreVersionContext.waitingText(0, shots: 1) == "1 new screenshot waits until then.")
        #expect(StoreVersionContext.waitingText(0, shots: 15) == "15 new screenshots wait until then.")
        #expect(StoreVersionContext.waitingText(1, shots: 5) == "1 suggestion and 5 new screenshots wait until then.")
        #expect(StoreVersionContext.waitingText(3, shots: 1) == "3 suggestions and 1 new screenshot wait until then.")
    }

    @Test func aVersionBeingWrittenHasNoAnswer() {
        #expect(Fixtures.liveOnly().answerTitle == nil)
        #expect(Fixtures.liveOnly(isStarted: true).answerTitle == nil)
        #expect(Fixtures.context(.prepareForSubmission).answerTitle == nil)
    }
}
