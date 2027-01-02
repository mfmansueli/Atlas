//
//  SampleReleaseState+Answers.swift
//  Atlas
//

import Foundation

/// The answers App Review would give, for what's waiting in the sample.
extension SampleReleaseState {
    /// Answers the review `id` is; the version follows when it's in it.
    func answer(_ answer: SampleReviewAnswer, to id: VersionSubmission.ID) {
        guard var submission = review?.submissions.first(where: { $0.id == id }) else { return }
        let hasVersion = submission.versionID != nil
        for index in submission.items.indices where submission.items[index].state == .readyForReview {
            let isVersion = submission.items[index].part.kind == .version
            // A rejected version holds what went with it; that isn't rejected.
            if answer == .rejection, hasVersion, !isVersion { continue }
            submission.items[index].state = answer == .approval ? .approved : .rejected
        }
        review?.submissions.removeAll { $0.id == id }
        switch answer {
        case .approval:
            submission.state = "COMPLETE"
            approved.formUnion(submission.items.filter { $0.state == .approved }.map(\.part.resourceID))
            if hasVersion { finished = submission }
        case .rejection:
            submission.state = "UNRESOLVED_ISSUES"
            review?.submissions.append(submission)
        }
        if hasVersion { phase = answer == .approval ? approvedPhase : .rejected }
        onChange?()
    }

    /// A page that came with the sample already in review: it gets a review
    /// of its own once the person answers it or takes it back.
    func makeReview(for part: ReviewItemPart) {
        guard review != nil, review?.submission(containing: part) == nil, !approved.contains(part.resourceID) else { return }
        let id = "sample-\(part.resourceID)"
        review?.submissions.append(VersionSubmission(
            id: id, state: "IN_REVIEW", submitted: SampleReleaseData.today, versionID: nil,
            items: [ReviewSubmissionItem(id: "\(id)-0", part: part, state: .readyForReview)]
        ))
        onChange?()
    }

    /// How App Review left `part`: nil while it isn't with it.
    func answer(for part: ReviewItemPart) -> SampleReviewProgress? {
        if approved.contains(part.resourceID) { return .approved }
        guard let submission = review?.submission(containing: part) else { return nil }
        let isRejected = submission.items.contains { $0.part == part && $0.state == .rejected }
        if isRejected { return .rejected }
        return submission.state == "IN_REVIEW" ? .inReview : .waiting
    }
}
