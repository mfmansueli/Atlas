//
//  DebugReleaseState.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Where a scene's version and its reviews are: it moves on as buttons are
/// pressed, and nothing leaves this Mac.
@MainActor
final class DebugReleaseState {
    var phase: DebugReleasePhase
    /// What App Review has and what's ready; nil has only the version's own
    /// review, from its phase.
    var review: ReviewSnapshot?
    /// The review an approved version came out of.
    var finished: VersionSubmission?
    /// What was submitted last, for tests.
    private(set) var submittedPlans: [SubmissionPlan] = []

    init(_ phase: DebugReleasePhase = .prepare, review: ReviewSnapshot? = nil, finished: VersionSubmission? = nil) {
        self.phase = phase
        self.review = review
        self.finished = finished
    }

    /// The review the version is in, when the scene says what's in it.
    var versionReview: VersionSubmission? {
        review?.submission(with: DebugReleaseData.versionID) ?? finished
    }

    func note(_ plan: SubmissionPlan) {
        submittedPlans.append(plan)
        if plan.version != nil { phase = .waiting }
        guard review != nil else { return }
        let id = "submission-\(submittedPlans.count)"
        let items = plan.orderedParts.enumerated().map { index, part in
            ReviewSubmissionItem(id: "\(id)-\(index)", part: part, state: .readyForReview)
        }
        // A rejected version goes again in the review it was in.
        review?.submissions.removeAll { $0.isOpen || ($0.versionID != nil && $0.versionID == plan.version?.id) }
        review?.submissions.append(VersionSubmission(
            id: id, state: "WAITING_FOR_REVIEW", submitted: DebugReleaseData.today, versionID: plan.version?.id, items: items
        ))
    }

    func cancel(_ id: VersionSubmission.ID) {
        let submission = review?.submissions.first { $0.id == id }
        review?.submissions.removeAll { $0.id == id }
        if review == nil || submission?.versionID != nil { phase = .prepare }
    }

    func sendAgain(_ id: VersionSubmission.ID) {
        change(id) { submission in
            submission.state = "WAITING_FOR_REVIEW"
            for index in submission.items.indices where submission.items[index].state == .rejected {
                submission.items[index].state = .readyForReview
            }
        }
        if review == nil || versionReview?.id == id { phase = .waiting }
    }

    /// Once nothing rejected is left, Apple finishes the review.
    func takeOut(_ itemID: ReviewSubmissionItem.ID) {
        guard let submission = review?.submissions.first(where: { $0.items.contains { $0.id == itemID } }) else { return }
        change(submission.id) { submission in
            for index in submission.items.indices where submission.items[index].id == itemID { submission.items[index].state = .removed }
        }
        guard var left = review?.submissions.first(where: { $0.id == submission.id }), left.rejectedItems.isEmpty else { return }
        review?.submissions.removeAll { $0.id == left.id }
        left.state = "COMPLETE"
        guard left.versionID != nil else { return }
        finished = left
        phase = .pending
    }

    private func change(_ id: VersionSubmission.ID, _ edit: (inout VersionSubmission) -> Void) {
        guard let index = review?.submissions.firstIndex(where: { $0.id == id }), var submission = review?.submissions[index] else { return }
        edit(&submission)
        review?.submissions[index] = submission
    }
}
#endif
