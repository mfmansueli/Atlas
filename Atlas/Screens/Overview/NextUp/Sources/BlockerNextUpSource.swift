//
//  BlockerNextUpSource.swift
//  Atlas
//

import Foundation

/// The version that can't be submitted, as one line for the menu bar: the
/// Overview's version card says the same, with a row for each thing.
struct BlockerNextUpSource: NextUpSource {
    var versionString: String
    var blockers: [SubmissionBlocker]
    /// Answers among them that Apple also wants by a day.
    var deadline: AgeRatingDeadline?

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        // A filing or a license some country asks for doesn't stop the
        // submission.
        let stopping = blockers.filter { blocker in
            if case let .appCompliance(_, _, asked) = blocker { return asked > 0 }
            return true
        }
        guard let first = stopping.first else { return [] }
        let answers = Self.answerCount(stopping)
        let others = OverviewVersionBuilder.otherBlockers(stopping)
        let title = OverviewVersionBuilder.waitingTitle(version: versionString, questions: answers, others: others)
        let detail = deadline?.needsLine ?? OverviewVersionBuilder.needsTitle
        return [NextUpEntry(
            impact: .blocksAppReview,
            // What stops the submission leads, whatever came in later.
            date: .distantFuture,
            row: OverviewRowContent(
                id: "blocker.\(versionString)", tone: .warn, lead: .symbol("exclamationmark.triangle.fill"), title: title,
                line: detail, action: .destination(first.destination)
            ),
            menuDetail: detail
        )]
    }

    /// The questions the version card asks: Age Rating's and App
    /// Compliance's.
    static func answerCount(_ blockers: [SubmissionBlocker]) -> Int {
        blockers.reduce(0) { total, blocker in
            switch blocker {
            case let .ageRating(unanswered): total + unanswered.count
            case let .appCompliance(_, _, asked): total + asked
            default: total
            }
        }
    }
}
