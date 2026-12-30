//
//  OverviewVersionBuilder+Review.swift
//  Atlas
//

import Foundation

/// What else goes to App Review, on the version card (README-DS §21): what
/// can go without this version, and the review without one. The card's
/// title is always about the version.
extension OverviewVersionBuilder {
    // MARK: - Can go without 1.4

    /// Opens the Submit sheet on its list. Only while the version itself
    /// can't go: once it can, Submit for Review… lists everything.
    var aloneGroup: OverviewRowGroup? {
        guard let submit = facts.submit else { return nil }
        let ready = submit.readyWithoutVersion
        guard let first = ready.first else { return nil }
        let row = OverviewRowContent(
            id: "readyAlone", tone: .neutral, lead: .symbol("arrow.up.circle"),
            title: ready.count == 1
                ? String(localized: "\(first.name) is ready", comment: "kind:title · an Overview row, something for App Review by its name")
                : String(localized: "\(ready.count) more things are ready", comment: "kind:title · an Overview row, things for App Review"),
            line: ready.count == 1 ? first.changeTitle : ready.map(\.name).formatted(.list(type: .and)),
            action: .submit(.list)
        )
        return OverviewRowGroup(id: "alone", title: isVersionOut ? Self.aloneOutTitle : aloneTitle, rows: [row])
    }

    private var aloneTitle: String {
        String(localized: "Can go without \(version)", comment: "kind:group-title · version card, what Apple can review without it")
    }

    private static var aloneOutTitle: String {
        String(localized: "Can go without a new version", comment: "kind:group-title · version card, what Apple can review now")
    }

    private var isVersionOut: Bool {
        switch facts.phase {
        case .pendingDeveloperRelease, .pendingAppleRelease, .phased, .live: true
        case .prepare, .waitingForReview, .inReview, .rejected, .accepted: false
        }
    }

    // MARK: - The review without a version

    /// "In a second review" while Apple has the version too, else "With
    /// Apple now". Its row says what's rejected, or how many wait.
    var secondReviewGroup: OverviewRowGroup? {
        guard let submit = facts.submit, let review = submit.withoutVersion else { return nil }
        let title = submit.withVersion == nil
            ? String(localized: "With Apple now", comment: "kind:title · a group of the Submit sheet")
            : String(localized: "In a second review", comment: "kind:group-title · version card, the review without a version")
        return OverviewRowGroup(id: "secondReview", title: title, rows: [secondReviewRow(review, submit: submit)])
    }

    private func secondReviewRow(_ review: VersionSubmission, submit: SubmitFacts) -> OverviewRowContent {
        let items = submit.shownItems(of: review)
        let names = items.map(submit.name(of:)).formatted(.list(type: .and))
        if let rejected = items.first(where: { $0.state == .rejected }) {
            return OverviewRowContent(
                id: "secondReview", tone: .warn, lead: .symbol("exclamationmark.triangle"),
                title: String(localized: "Apple rejected \(submit.name(of: rejected))", comment: "kind:title · Submit sheet and Overview, by its name"),
                line: items.count == 1 ? nil : names, action: .submit(.inside(review.id))
            )
        }
        return OverviewRowContent(
            id: "secondReview", tone: .accent, lead: .symbol("clock"),
            title: items.count == 1
                ? submit.title(of: review)
                : String(localized: "\(items.count) things without a version", comment: "kind:title · an Overview row, a review without a version"),
            line: items.count == 1 ? SubmitSentRow.state(of: review).text : names, action: .submit(.inside(review.id))
        )
    }

    // MARK: - What went with the version

    /// Everything in the version's review but the version.
    var sentWithVersion: [ReviewSubmissionItem] {
        guard let submission = facts.submission else { return [] }
        let items = facts.submit?.shownItems(of: submission) ?? submission.activeItems
        return items.filter { $0.part.kind != .version }
    }

    var isJustSent: Bool {
        facts.submission != nil && facts.submit?.justSentID == facts.submission?.id
    }

    /// See What's Inside, when there's more than the version to see.
    var insideButton: OverviewVersionButton? {
        guard let submission = facts.submission, !sentWithVersion.isEmpty else { return nil }
        return OverviewVersionButton(
            id: "inside", title: String(localized: "See What’s Inside", comment: "kind:button · opens the review an event or a version is in"),
            action: .submit(.inside(submission.id))
        )
    }

    /// The version was accepted, and something Apple rejected holds it.
    var heldByRejected: OverviewVersionContent? {
        guard let submission = facts.submission, let submit = facts.submit else { return nil }
        let rejected = sentWithVersion.filter { $0.state == .rejected }
        guard let first = rejected.first else { return nil }
        let name = submit.name(of: first)
        let isOne = rejected.count == 1
        return OverviewVersionContent(
            steps: OverviewVersionStep.steps(.inReview),
            title: isOne
                ? String(localized: "Apple rejected \(name)", comment: "kind:title · Submit sheet and Overview, by its name")
                : String(localized: "Apple rejected \(rejected.count) things sent with \(version)", comment: "kind:title · version card, 1.4"),
            sentence: isOne
                ? String(localized: "\(version) was accepted, but it waits for this.", comment: "kind:description · version card, held by a rejected item")
                : String(localized: "\(version) was accepted, but it waits for them.", comment: "kind:description · version card, held by rejected items"),
            buttons: [OverviewVersionButton(
                id: "fixRejected",
                title: isOne ? SubmitInsideBuilder.fixTitle(name) : String(
                    localized: "See What’s Inside", comment: "kind:button · opens the review an event or a version is in"
                ),
                action: .submit(.inside(submission.id)), isPrimary: true
            )],
            groups: [secondReviewGroup, aloneGroup].compactMap(\.self)
        )
    }
}
