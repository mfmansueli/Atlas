//
//  SampleReleaseState.swift
//  Atlas
//

import Foundation

/// Where a scene's version and its reviews are: it moves on as buttons are
/// pressed, and nothing leaves this Mac.
@MainActor
final class SampleReleaseState {
    var phase: SampleReleasePhase
    /// What App Review has and what's ready; nil has only the version's own
    /// review, from its phase.
    var review: ReviewSnapshot?
    /// The review an approved version came out of.
    var finished: VersionSubmission?
    /// The pages and events an answer approved, by resource ID.
    var approved: Set<String> = []
    /// The pages and events taken back from a review, by resource ID.
    var takenBack: Set<String> = []
    /// What happens once App Review approves 1.4, and whether it then goes
    /// to a few people at a time: as App Information or Submit left it.
    private(set) var timing = ReleaseTiming(releaseType: SampleFacts.release.rawValue, earliestReleaseDate: nil)
    private(set) var isPhased = true
    /// What was submitted last, for tests.
    private(set) var submittedPlans: [SubmissionPlan] = []
    /// Told after every step, so the Sample App saves where it is.
    var onChange: (() -> Void)?

    init(_ phase: SampleReleasePhase = .prepare, review: ReviewSnapshot? = nil, finished: VersionSubmission? = nil) {
        self.phase = phase
        self.review = review
        self.finished = finished
    }

    /// The review the version is in, when the scene says what's in it.
    var versionReview: VersionSubmission? {
        review?.submission(with: SampleReleaseData.versionID) ?? finished
    }

    func note(_ plan: SubmissionPlan) {
        defer { onChange?() }
        submittedPlans.append(plan)
        takenBack.subtract(plan.parts.map(\.resourceID))
        if let version = plan.version {
            phase = .waiting
            timing = version.timing
            isPhased = version.isPhased ?? false
        }
        guard review != nil else { return }
        let id = "submission-\(submittedPlans.count)"
        let items = plan.orderedParts.enumerated().map { index, part in
            ReviewSubmissionItem(id: "\(id)-\(index)", part: part, state: .readyForReview)
        }
        // A rejected version goes again in the review it was in.
        review?.submissions.removeAll { $0.isOpen || ($0.versionID != nil && $0.versionID == plan.version?.id) }
        review?.submissions.append(VersionSubmission(
            id: id, state: "WAITING_FOR_REVIEW", submitted: SampleReleaseData.today, versionID: plan.version?.id, items: items
        ))
    }

    /// How 1.4 goes out, chosen in App Information or read back.
    func setRelease(_ timing: ReleaseTiming, isPhased: Bool? = nil) {
        defer { onChange?() }
        self.timing = timing
        if let isPhased { self.isPhased = isPhased }
    }

    /// Where an approved 1.4 is: waiting for Release Now or its day, or on
    /// the App Store already.
    var approvedPhase: SampleReleasePhase {
        timing == .afterApproval ? releasedPhase : .pending
    }

    var releasedPhase: SampleReleasePhase { isPhased ? .phased : .live }

    /// Released, paused or out to everyone.
    func move(to phase: SampleReleasePhase) {
        defer { onChange?() }
        self.phase = phase
    }

    func cancel(_ id: VersionSubmission.ID) {
        defer { onChange?() }
        let submission = review?.submissions.first { $0.id == id }
        review?.submissions.removeAll { $0.id == id }
        takenBack.formUnion(submission?.items.map(\.part.resourceID) ?? [])
        if review == nil || submission?.versionID != nil { phase = .prepare }
    }

    func sendAgain(_ id: VersionSubmission.ID) {
        defer { onChange?() }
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
        defer { onChange?() }
        guard let submission = review?.submissions.first(where: { $0.items.contains { $0.id == itemID } }) else { return }
        change(submission.id) { submission in
            for index in submission.items.indices where submission.items[index].id == itemID { submission.items[index].state = .removed }
        }
        guard var left = review?.submissions.first(where: { $0.id == submission.id }), left.rejectedItems.isEmpty else { return }
        review?.submissions.removeAll { $0.id == left.id }
        left.state = "COMPLETE"
        guard left.versionID != nil else { return }
        finished = left
        phase = approvedPhase
    }

    private func change(_ id: VersionSubmission.ID, _ edit: (inout VersionSubmission) -> Void) {
        guard let index = review?.submissions.firstIndex(where: { $0.id == id }), var submission = review?.submissions[index] else { return }
        edit(&submission)
        review?.submissions[index] = submission
    }
}
