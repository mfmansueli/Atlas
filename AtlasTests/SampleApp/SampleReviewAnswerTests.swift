//
//  SampleReviewAnswerTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Nobody at Apple gets a review of the Sample App: the person chooses its
/// answer.
@MainActor
@Suite("Sample App · App Review's answer")
struct SampleReviewAnswerTests {
    private typealias Reviews = SampleReviewSnapshots

    /// 1.4 and the Private diary page, waiting in one review.
    private func waiting(withVersion: Bool = true) -> SampleReleaseState {
        let parts = (withVersion ? [Reviews.versionPart] : []) + [Reviews.diaryPart]
        let submission = VersionSubmission(
            id: "review", state: "WAITING_FOR_REVIEW", submitted: SampleReleaseData.today, versionID: withVersion ? SampleReleaseData.versionID : nil,
            items: parts.enumerated().map { ReviewSubmissionItem(id: "item-\($0.offset)", part: $0.element, state: .readyForReview) }
        )
        return SampleReleaseState(withVersion ? .waiting : .prepare, review: Reviews.snapshot(submissions: [submission]))
    }

    @Test func anApprovalApprovesEverythingInIt() {
        let state = waiting()
        #expect(state.answer(for: Reviews.diaryPart) == .waiting)
        state.answer(.approval, to: "review")
        #expect(state.phase == .pending)
        #expect(state.answer(for: Reviews.diaryPart) == .approved)
        #expect(state.review?.submissions.isEmpty == true)
        #expect(state.finished?.id == "review")
    }

    @Test func aRejectedVersionHoldsWhatWentWithIt() {
        let state = waiting()
        state.answer(.rejection, to: "review")
        #expect(state.phase == .rejected)
        #expect(state.answer(for: Reviews.versionPart) == .rejected)
        #expect(state.answer(for: Reviews.diaryPart) == .waiting)
    }

    @Test func aPageAloneLeavesTheVersionWhereItWas() {
        let state = waiting(withVersion: false)
        state.answer(.rejection, to: "review")
        #expect(state.phase == .prepare)
        #expect(state.answer(for: Reviews.diaryPart) == .rejected)
    }

    /// The sample comes with a page already in review, and no review of it.
    @Test func aPageThatCameInReviewCanBeAnsweredOrTakenBack() throws {
        let part = ReviewItemPart(kind: .productPage, resourceID: "sleep-v2")
        let state = SampleReleaseState(.prepare, review: Reviews.snapshot())
        state.makeReview(for: part)
        state.makeReview(for: part)
        #expect(state.review?.submissions.count == 1)
        #expect(state.answer(for: part) == .inReview)

        let id = try #require(state.review?.submission(containing: part)).id
        state.cancel(id)
        #expect(state.answer(for: part) == nil)
        #expect(state.takenBack == ["sleep-v2"])
        #expect(state.phase == .prepare)

        state.makeReview(for: part)
        state.answer(.rejection, to: id)
        #expect(state.answer(for: part) == .rejected)
    }
}
