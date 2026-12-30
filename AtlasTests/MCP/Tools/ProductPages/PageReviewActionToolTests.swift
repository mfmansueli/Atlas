//
//  PageReviewActionToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `propose_page_review_action`'s refusals: each action only where the
/// page's own button would be there. The person presses it.
@MainActor
@Suite("Product page review actions over MCP")
struct PageReviewActionToolTests {
    private let draft = ProductPage(id: "draft", name: "Private Diary", url: nil, isVisible: false, versions: [], isDraft: true)

    @Test func aDraftCanBeSubmittedButNotCancelledOrVersioned() {
        #expect(ProposePageReviewActionTool.refusal(.submit, page: draft) == nil)
        #expect(ProposePageReviewActionTool.refusal(.cancelSubmission, page: draft)?.contains("isn’t with App Review") == true)
        #expect(ProposePageReviewActionTool.refusal(.newVersion, page: draft)?.hasPrefix("Only an approved page") == true)
    }

    @Test func anApprovedPageStartsANewVersionBeforeItsSubmitted() throws {
        let page = try #require(SampleProductPagesData.pages.first { $0.editing?.state.isApproved == true && $0.nextVersion == nil })
        #expect(ProposePageReviewActionTool.refusal(.newVersion, page: page) == nil)
        #expect(ProposePageReviewActionTool.refusal(.submit, page: page)?.contains("Suggest newVersion first") == true)
    }

    /// Accepted isn't approved: something else of its submission isn't yet.
    @Test func anAcceptedPageIsntCalledApproved() throws {
        let page = ProductPage(
            id: "sleep", name: "Sleep", url: nil, isVisible: false, versions: [ProductPageVersion(id: "sleep-v1", number: 1, state: .accepted)]
        )
        let refusal = try #require(ProposePageReviewActionTool.refusal(.submit, page: page))
        #expect(refusal.hasPrefix("Apple accepted “Sleep”. It isn’t out yet"))
        #expect(!refusal.contains("approved"))
        #expect(!refusal.contains("newVersion"))
    }

    /// The review the page is in is found when the person confirms.
    @Test func cancellingNeedsAPageWithAppReview() {
        let page = SampleProductPagesData.pushedPrivateDiary(.waitingForReview)
        #expect(ProposePageReviewActionTool.refusal(.cancelSubmission, page: page) == nil)
        #expect(ProposePageReviewActionTool.refusal(.submit, page: page)?.contains("with App Review already") == true)
    }
}
#endif
