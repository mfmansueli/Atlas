//
//  OverviewVersionBuilder+Sample.swift
//  Atlas
//

import Foundation

/// The version card while the Sample App's submission waits: the person
/// chooses App Review's answer (README-DS §29).
extension OverviewVersionBuilder {
    var inSampleReview: OverviewVersionContent {
        OverviewVersionContent(
            steps: OverviewVersionStep.steps(.inReview),
            title: SampleText.waitingTitle(version), sentence: SampleText.waitingDetail,
            buttons: [
                OverviewVersionButton(id: "showRejection", title: SampleText.showRejection, action: .showSampleAnswer(.rejection)),
                OverviewVersionButton(id: "showApproval", title: SampleText.showApproval, action: .showSampleAnswer(.approval), isPrimary: true),
            ],
            groups: [inThisReviewGroup, secondReviewGroup, aloneGroup].compactMap(\.self)
        )
    }

    /// "5 things you submitted": what's inside, where Cancel Submission is.
    private var inThisReviewGroup: OverviewRowGroup? {
        guard let submission = facts.submission else { return nil }
        let count = sentWithVersion.count + 1
        return OverviewRowGroup(
            id: "inThisReview", title: String(localized: "In this review", comment: "kind:group-title · version card, in the Sample App"),
            rows: [OverviewRowContent(
                id: "submitted", tone: .accent, lead: .symbol("clock"), title: SampleText.inThisReview(count), line: SampleText.seeOrCancel,
                action: .submit(.inside(submission.id))
            )]
        )
    }
}
