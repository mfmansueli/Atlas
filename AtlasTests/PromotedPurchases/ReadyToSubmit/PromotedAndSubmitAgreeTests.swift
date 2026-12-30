//
//  PromotedAndSubmitAgreeTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// One picture, two places: what Pricing → Promoted says of it, and
/// whether the Submit sheet sends it. They never disagree.
@Suite("Promoted and the Submit sheet agree")
struct PromotedAndSubmitAgreeTests {
    private typealias Data = PromotedTestData

    /// Where the purchase stands, however it got there.
    struct Case: CustomTestStringConvertible, Sendable {
        var testDescription: String
        var versions: [PurchaseVersion]
        var replaced: Set<String> = []
        var isQueued = false
    }

    private static let states = ["PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW", "WAITING_FOR_REVIEW", "IN_REVIEW", "ACCEPTED", "REJECTED", "DEVELOPER_REJECTED"]

    private static let cases: [Case] = [[], [Data.version(1, "APPROVED", picture: "a")]].flatMap { before in
        states.flatMap { state in
            [("", false, false), (", replaced", true, false), (", queued", false, true)].map { words, isReplaced, isQueued in
                Case(
                    testDescription: (before.isEmpty ? "First picture, " : "Another picture, ") + state + words,
                    versions: before + [Data.version(2, state, picture: "b")], replaced: isReplaced ? ["b"] : [], isQueued: isQueued
                )
            }
        }
    }

    private func status(_ test: Case) -> PromotedPurchaseStatus {
        PromotedPurchaseStatus(PromotedPurchaseFacts(
            promotion: Data.promotion(Data.annual, test.versions.count > 1 ? .approved : .prepareForSubmission),
            history: PurchaseVersionHistory(test.versions), hasQueuedPicture: test.isQueued, replacedPictureIDs: test.replaced
        ))
    }

    private func item(_ test: Case) -> ReviewItem? {
        let purchase = ReviewPurchase(
            kind: .subscription, id: Data.annual.id, name: "Lumen Plus Annual", type: .autoRenewable, state: "READY_TO_SUBMIT",
            history: PurchaseVersionHistory(test.versions), hasReviewScreenshot: true
        )
        let snapshot = ReviewSnapshot(
            platform: "IOS", submissions: [], liveVersion: "1.3", purchases: [purchase], replacedPictureIDs: test.replaced, approvedTypes: [.autoRenewable]
        )
        return ReviewItemBuilder(snapshot: snapshot, queuedPictures: test.isQueued ? [Data.annual] : []).items().first
    }

    @Test(arguments: cases)
    func theySayTheSame(_ test: Case) {
        let item = item(test)
        switch status(test) {
        case .readyToSubmit:
            #expect(item != nil)
            #expect(item?.problem == nil)
            #expect(item?.caution == nil)
        case .rejected:
            #expect(item?.caution == "Apple rejected it last time. Check its picture and texts.")
            #expect(item?.problem == nil, "Apple gives no reason, so nothing locks it")
        case .inReview:
            #expect(item == nil)
        case .notPushed:
            // Submit pushes it first; what Apple has now waits its turn.
            #expect(item?.problem == nil)
        default:
            Issue.record("A picture that isn't on the App Store is one of the four")
        }
    }

    /// New texts alone aren't a picture: Promoted has nothing to say.
    @Test func newTextsGoWithoutPromotedSayingSo() {
        let text = PurchaseVersion.Text(name: "Annual", detail: "Everything, for a year")
        let test = Case(testDescription: "Texts", versions: [
            Data.version(1, "APPROVED", picture: "a"), Data.version(2, "PREPARE_FOR_SUBMISSION", picture: "a", texts: ["en-US": text]),
        ])
        #expect(status(test) == .onAppStore)
        #expect(item(test)?.change == .newTexts)
    }
}
