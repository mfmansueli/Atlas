//
//  ReleaseViewModel+SampleReview.swift
//  Atlas
//

import Foundation

/// The Sample App's App Review: the person chooses the answer.
extension ReleaseViewModel {
    /// Where the sample's version and reviews are; nil in a real account.
    var sampleState: SampleReleaseState? {
        SampleStage.isOpen ? (services.release as? SampleReleaseServices)?.state : nil
    }

    /// The same on the review a page or an event is in.
    func showSampleAnswer(_ answer: SampleReviewAnswer, containing part: ReviewItemPart) async {
        sampleState?.makeReview(for: part)
        if status == nil { await load() }
        await readReview(force: true)
        guard let submission = review?.submission(containing: part) else { return }
        await showSampleAnswer(answer, to: submission.id)
    }

    /// What Submit's toast says in the sample.
    func sampleSentText(_ plan: SubmissionPlan, count: Int) -> String {
        if plan.version != nil, status?.phase == .rejected { return SampleText.submittedAgain }
        if count == 1, plan.parts.allSatisfy({ $0.kind == .productPage }) { return SampleText.pageSubmitted }
        return SampleText.submitted(count)
    }

    /// Show a Rejection or Show an Approval on the review `id` is, or on the
    /// version's.
    func showSampleAnswer(_ answer: SampleReviewAnswer, to id: VersionSubmission.ID? = nil) async {
        guard let sampleState, let id = id ?? status?.submission?.id else { return }
        let isVersions = id == status?.submission?.id
        if answer == .rejection, isVersions {
            RejectionStore.shared.set(SampleRejection.report(version: versionString))
        }
        sampleState.answer(answer, to: id)
        onMessage(answer == .approval ? SampleText.approved : SampleText.pageRejected)
        await loadAfterWrite()
        await readReview(force: true)
        onChanged()
    }
}
