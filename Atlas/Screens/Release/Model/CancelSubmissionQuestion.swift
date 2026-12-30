//
//  CancelSubmissionQuestion.swift
//  Atlas
//

import Foundation

/// The one question before Cancel Submission…, wherever it's asked: Apple
/// takes everything in the review back, and what it had accepted has to be
/// submitted again.
struct CancelSubmissionQuestion: Hashable, Sendable {
    /// What it's called: "1.4", "Private diary".
    var name: String
    /// How many other things are in the review.
    var others = 0
    /// The version is in it, and can be edited again once it's back.
    var hasVersion = true

    init(name: String, others: Int = 0, hasVersion: Bool = true) {
        self.name = name
        self.others = others
        self.hasVersion = hasVersion
    }

    /// About `submission` as `facts` names what's in it.
    init(_ submission: VersionSubmission, facts: SubmitFacts) {
        let shown = facts.shownItems(of: submission)
        hasVersion = submission.versionID != nil
        if let version = shown.first(where: { $0.part.kind == .version }) {
            name = version.name ?? facts.name(of: version)
            others = shown.count - 1
        } else if let id = submission.versionID, let version = facts.names[ReviewItemPart(kind: .version, resourceID: id)] {
            // What's in it wasn't read in full: it's still the version's.
            name = version
            others = shown.count
        } else {
            name = shown.first.map(facts.name(of:)) ?? facts.title(of: submission)
            others = max(shown.count - 1, 0)
        }
    }

    var title: String {
        others == 0
            ? String(localized: "Take \(name) back from App Review?")
            : String(
                localized: "Take \(name) and \(others) more back from App Review?",
                comment: "kind:confirmation · Cancel Submission, what’s in the review and how many more"
            )
    }

    var message: String {
        guard others > 0 else {
            return hasVersion
                ? String(
                    localized: "You can edit \(name) again. Submitting it later starts the review over.",
                    comment: "kind:confirmation · Cancel Submission"
                )
                : String(localized: "Submitting it later starts the review over.", comment: "kind:confirmation · Cancel Submission")
        }
        return String(
            localized: "Everything in this review comes back. What Apple already accepted has to be submitted again.",
            comment: "kind:confirmation · Cancel Submission, a review of several things"
        )
    }
}
