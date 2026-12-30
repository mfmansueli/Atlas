//
//  PromotedPurchaseStatusTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Every row of README-DS §24's "When": one state out of the promotion's
/// and its picture's.
@Suite("Promoted purchase status")
struct PromotedPurchaseStatusTests {
    private typealias Data = PromotedTestData

    private func status(
        _ review: PromotedPurchase.Review?, _ versions: [PurchaseVersion], queuedPicture: Bool = false, stops: Bool = false, missingCode: Bool = false,
        replaced: Set<String> = []
    ) -> PromotedPurchaseStatus {
        PromotedPurchaseStatus(PromotedPurchaseFacts(
            promotion: Data.promotion(Data.annual, review), history: PurchaseVersionHistory(versions), isQueuedToStop: stops,
            hasQueuedPicture: queuedPicture, isAppMissingCode: missingCode, replacedPictureIDs: replaced
        ))
    }

    private let live = PromotedTestData.version(1, "APPROVED", picture: "a")

    @Test func oneThatWasOnlyAddedIsNotPushed() {
        #expect(PromotedPurchaseStatus(PromotedPurchaseFacts(promotion: nil, history: PurchaseVersionHistory([]))) == .notPushed(replacesPicture: false))
    }

    @Test func anUploadedPictureIsReadyToSubmitNotInReview() {
        #expect(status(.prepareForSubmission, [Data.version(1, "PREPARE_FOR_SUBMISSION", picture: "a")]) == .readyToSubmit(replacesPicture: false))
        #expect(status(.approved, [live, Data.version(2, "PREPARE_FOR_SUBMISSION", picture: "b")]) == .readyToSubmit(replacesPicture: true))
    }

    @Test(arguments: ["WAITING_FOR_REVIEW", "IN_REVIEW"])
    func applesReviewSaysSo(state: String) {
        #expect(status(.inReview, [Data.version(1, state, picture: "a")]) == .inReview(replacesPicture: false))
        #expect(status(.approved, [live, Data.version(2, state, picture: "b")]) == .inReview(replacesPicture: true))
    }

    @Test func aRejectionKeepsTheOneBefore() {
        #expect(status(.rejected, [Data.version(1, "REJECTED", picture: "a")]) == .rejected(keepsPicture: false))
        #expect(status(.approved, [live, Data.version(2, "REJECTED", picture: "b")]) == .rejected(keepsPicture: true))
    }

    /// App Store Connect may go on calling the version rejected until it's
    /// submitted again.
    @Test func aPictureReplacedSinceIsReadyToSubmit() {
        let versions = [Data.version(1, "REJECTED", picture: "new")]
        #expect(status(.rejected, versions, replaced: ["new"]) == .readyToSubmit(replacesPicture: false))
        #expect(status(.rejected, versions, replaced: ["other"]) == .rejected(keepsPicture: false))
    }

    /// A new version starts with a copy of the picture people see: new
    /// texts alone aren't a new picture.
    @Test func newTextsAloneChangeNothing() {
        #expect(status(.approved, [live, Data.version(2, "PREPARE_FOR_SUBMISSION", picture: "a")]) == .onAppStore)
    }

    @Test func onTheAppStoreAndWithoutAPicture() {
        #expect(status(.approved, [live]) == .onAppStore)
        #expect(status(.prepareForSubmission, []) == .needsPicture)
        #expect(status(.prepareForSubmission, [live]) == .approved)
    }

    @Test func withoutTheCodeItWaitsForTheApp() {
        #expect(status(.approved, [live], missingCode: true) == .waitingForApp(pictureIsReady: false))
        let draft = Data.version(1, "PREPARE_FOR_SUBMISSION", picture: "a")
        #expect(status(.prepareForSubmission, [draft], missingCode: true) == .waitingForApp(pictureIsReady: true))
        let rejected = Data.version(1, "REJECTED", picture: "a")
        #expect(status(.rejected, [rejected], missingCode: true) == .rejected(keepsPicture: false), "The person can fix that now")
    }

    @Test func whatWaitsInTheQueueComesFirst() {
        #expect(status(.approved, [live], stops: true) == .leaving)
        #expect(status(.approved, [live], queuedPicture: true) == .notPushed(replacesPicture: true))
        #expect(status(.rejected, [Data.version(1, "REJECTED", picture: "a")], queuedPicture: true) == .notPushed(replacesPicture: false))
    }

    @Test func onlyWhatPeopleSeeIsLive() {
        #expect(PromotedPurchaseStatus.onAppStore.isLive)
        #expect(PromotedPurchaseStatus.inReview(replacesPicture: true).isLive)
        #expect(PromotedPurchaseStatus.notPushed(replacesPicture: true).isLive)
        #expect(!PromotedPurchaseStatus.inReview(replacesPicture: false).isLive)
        #expect(!PromotedPurchaseStatus.approved.isLive)
        #expect(!PromotedPurchaseStatus.leaving.isLive)
        #expect(!PromotedPurchaseStatus.waitingForApp(pictureIsReady: false).isLive)
    }
}
