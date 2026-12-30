//
//  PurchaseNextStageTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Whether a purchase's next version is ready for App Review: what
/// Pricing → Promoted and the Submit sheet both ask.
@Suite("Purchase versions · Ready to submit")
struct PurchaseNextStageTests {
    private typealias Data = PromotedTestData

    private let live = PromotedTestData.version(1, "APPROVED", picture: "a")

    private func history(_ versions: PurchaseVersion...) -> PurchaseVersionHistory { PurchaseVersionHistory(versions) }

    @Test func aNewPictureIsReady() {
        let history = history(live, Data.version(2, "PREPARE_FOR_SUBMISSION", picture: "b"))
        #expect(history.nextStage(replacedPictureIDs: []) == .readyToSubmit)
        #expect(history.newPictureStage(replacedPictureIDs: []) == .readyToSubmit)
        #expect(!history.hasNewTexts)
    }

    @Test func newTextsAloneCountToo() {
        let text = PurchaseVersion.Text(name: "Annual", detail: "Everything, for a year")
        let history = history(live, Data.version(2, "PREPARE_FOR_SUBMISSION", picture: "a", texts: ["en-US": text]))
        #expect(history.nextStage(replacedPictureIDs: []) == .readyToSubmit)
        #expect(history.newPictureStage(replacedPictureIDs: []) == nil)
        #expect(history.hasNewTexts)
    }

    /// A language taken out has nothing to name, and is new all the same.
    @Test func aLanguageTakenOutIsNew() {
        let text = PurchaseVersion.Text(name: "Annual", detail: "Everything, for a year")
        let history = history(
            Data.version(1, "APPROVED", texts: ["en-US": text, "de-DE": text]), Data.version(2, "PREPARE_FOR_SUBMISSION", texts: ["en-US": text])
        )
        #expect(history.newTextLocales.isEmpty)
        #expect(history.hasNewTexts)
    }

    @Test func nothingNextIsNothingToSend() {
        #expect(history(live).nextStage(replacedPictureIDs: ["a"]) == nil)
        #expect(!history(live).hasNewTexts)
    }

    @Test func whatAppleHasStaysInReview() {
        let history = history(Data.version(1, "IN_REVIEW", picture: "a"))
        #expect(history.nextStage(replacedPictureIDs: []) == .inReview)
        #expect(history.nextStage(replacedPictureIDs: ["a"]) == .inReview)
    }

    @Test func aRejectedOneIsReadyOnceItsPictureWasReplaced() {
        let history = history(live, Data.version(2, "REJECTED", picture: "b"))
        #expect(history.nextStage(replacedPictureIDs: []) == .rejected)
        #expect(history.nextStage(replacedPictureIDs: ["a"]) == .rejected, "Another picture was replaced")
        #expect(history.nextStage(replacedPictureIDs: ["b"]) == .readyToSubmit)
    }
}
