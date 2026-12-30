//
//  ProductPagesViewModel+SampleReview.swift
//  Atlas
//

// A page after Submit in the Sample App (README-DS §29): nobody at Apple
// gets it, so the person chooses the answer to see.
extension ProductPagesViewModel {
    /// Nil where the page says the same as in a real account.
    func sampleNote(of page: ProductPage, state: ProductPageState) -> ProductPageStatusNote? {
        switch state {
        case .prepareForSubmission, .readyForReview:
            guard page.approved == nil, pendingCount(of: page) == 0 else { return nil }
            return ProductPageStatusNote(tone: .waiting, title: SampleText.pagePushedTitle, message: SampleText.pagePushedDetail)
        case .waitingForReview, .inReview:
            return ProductPageStatusNote(tone: .waiting, title: SampleText.pageWaiting, message: SampleText.waitingDetail, action: .sampleAnswer)
        case .rejected:
            return ProductPageStatusNote(tone: .problem, title: SampleText.pageRejected, message: SampleText.pageRejectedDetail)
        case .approved where isVisible(page) && !isPreparingNewVersion(page):
            return ProductPageStatusNote(
                tone: .fine, title: SampleText.pageApproved, message: SampleText.pageApprovedDetail, action: canChange ? .edit : nil
            )
        case .accepted, .approved, .replacedWithNewVersion:
            return nil
        }
    }

    /// Show a Rejection or Show an Approval on the page's review.
    func showSampleAnswer(_ answer: SampleReviewAnswer, to page: ProductPage) async {
        guard let version = page.editing else { return }
        await answerSample(answer, ReviewItemPart(kind: .productPage, resourceID: version.id))
        await load(force: true)
    }
}
