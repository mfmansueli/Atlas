//
//  SubmitSentRow.swift
//  Atlas
//

import Foundation

/// A review Apple has, as one row of the list: what's in it, where it is,
/// and Open.
struct SubmitSentRow {
    let facts: SubmitFacts

    func row(_ submission: VersionSubmission) -> SubmitRow {
        let isRejected = submission.hasUnresolvedIssues
        return SubmitRow(
            id: "submission.\(submission.id)", lead: isRejected ? .symbol("exclamationmark.triangle") : .symbol("clock"),
            title: title(of: submission), state: Self.state(of: submission), lines: [SubmitRow.Line(text: line(of: submission))],
            button: SubmitRow.Button(
                title: String(localized: "Open", comment: "kind:button · Submit sheet, what’s inside a review"),
                action: .showInside(submission.id), isLink: true
            )
        )
    }

    /// A review with the version is called by the version.
    private func title(of submission: VersionSubmission) -> String {
        guard let version = facts.shownItems(of: submission).first(where: { $0.part.kind == .version }) else { return facts.title(of: submission) }
        return facts.name(of: version)
    }

    static func state(of submission: VersionSubmission) -> SubmitRow.Tag {
        if submission.hasUnresolvedIssues {
            return SubmitRow.Tag(text: String(localized: "Rejected"), style: .rejected)
        }
        if submission.isCanceling {
            return SubmitRow.Tag(text: String(localized: "Coming back", comment: "kind:badge · a review Apple is taking out"), style: .neutral)
        }
        return submission.isInReview ? inReview : waiting
    }

    static var inReview: SubmitRow.Tag {
        SubmitRow.Tag(text: String(localized: "In review"), style: .withApple)
    }

    static var waiting: SubmitRow.Tag {
        SubmitRow.Tag(text: String(localized: "Waiting for review"), style: .withApple)
    }

    /// "Sent Nov 16 with Lumen Plus Family", "Sent today, without a version".
    private func line(of submission: VersionSubmission) -> String {
        let sent = Self.sent(submission, now: facts.now)
        guard submission.versionID != nil else {
            return String(localized: "\(sent), without a version", comment: "kind:description · Submit sheet, after “Sent today”")
        }
        let others = facts.shownItems(of: submission).filter { $0.part.kind != .version }
        guard let first = others.first else { return sent }
        let name = facts.name(of: first)
        return others.count == 1
            ? String(localized: "\(sent) with \(name)", comment: "kind:description · Submit sheet, after “Sent Nov 16”")
            : String(localized: "\(sent) with \(name) and \(others.count - 1) more", comment: "kind:description · Submit sheet, after “Sent Nov 16”")
    }

    /// "Sent Nov 16", "Sent today", "Sent".
    static func sent(_ submission: VersionSubmission, now: Date, calendar: Calendar = .current) -> String {
        if SampleStage.isOpen { return SampleText.submittedOn(submission.submitted, now: now, calendar: calendar) }
        guard let date = submission.submitted else { return String(localized: "Sent", comment: "kind:description · Submit sheet, a review without its day") }
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "Sent today", comment: "kind:description · Submit sheet, a review’s day") }
        return String(localized: "Sent \(ReviewText.day(date))", comment: "kind:description · Submit sheet, a review’s day, Nov 16")
    }
}
