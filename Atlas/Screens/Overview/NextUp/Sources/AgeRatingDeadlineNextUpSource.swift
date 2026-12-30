//
//  AgeRatingDeadlineNextUpSource.swift
//  Atlas
//

import Foundation

/// The age rating answers Apple wants from every app by a day, for an app
/// whose version doesn't wait on them: most often one that's only on the
/// App Store.
struct AgeRatingDeadlineNextUpSource: NextUpSource {
    var deadline: AgeRatingDeadline

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        [NextUpEntry(
            impact: .blocksAppReview,
            date: .distantFuture,
            row: OverviewRowContent(
                id: "ageRating.deadline", tone: .warn, lead: .symbol("questionmark.circle"), title: deadline.title, line: deadline.needsLine,
                action: .destination(SubmissionBlocker.ageRating(unanswered: deadline.open).destination)
            ),
            menuDetail: deadline.needsLine
        )]
    }
}
