//
//  OverviewVersionBuilder+Submitted.swift
//  Atlas
//

import Foundation

/// The version card once Apple has the version.
extension OverviewVersionBuilder {
    var inReview: OverviewVersionContent {
        if facts.isCanceling {
            return OverviewVersionContent(
                steps: OverviewVersionStep.steps(.inReview),
                title: String(localized: "Apple is taking \(version) out of review", comment: "kind:title · version card"),
                sentence: String(localized: "This can take a few minutes. Then you can change it.", comment: "kind:description · version card")
            )
        }
        let sent = facts.sentAt.map { date in
            String(
                localized: "You sent it \(AnalyticsText.moment(date, now: facts.now)). Atlas tells you when Apple answers.",
                comment: "kind:description · version card; e.g. “You sent it today at 10:12.”"
            )
        } ?? String(localized: "Atlas tells you when Apple answers.", comment: "kind:description · version card")
        return OverviewVersionContent(
            steps: OverviewVersionStep.steps(.inReview),
            title: facts.phase == .inReview
                ? String(localized: "Apple is reviewing \(version)", comment: "kind:title · version card")
                : String(localized: "\(version) is waiting for Apple", comment: "kind:title · version card"),
            sentence: sent,
            buttons: [OverviewVersionButton(
                id: "cancel", title: String(localized: "Cancel Submission…", comment: "kind:button · version card"),
                action: .release(.cancelSubmission), isEnabled: facts.canCancel
            )]
        )
    }

    /// Apple doesn't send its message to apps like Atlas: the reason is
    /// never guessed before the person pastes it.
    var rejected: OverviewVersionContent {
        let store = OverviewVersionButton(
            id: "appStoreConnect", title: String(localized: "Open App Store Connect"), action: .openAppStoreConnect
        )
        let again = OverviewVersionButton(
            id: "resubmit", title: String(localized: "Submit Again…", comment: "kind:button · version card, after a rejection"), action: .submitAgain
        )
        let steps = OverviewVersionStep.steps(.rejected)
        if let report = facts.rejection {
            let count = report.fixes.count
            return OverviewVersionContent(
                steps: steps,
                title: count == 1
                    ? String(localized: "Read 1 fix, then submit \(version) again", comment: "kind:title · version card, after a rejection")
                    : String(localized: "Read \(count) fixes, then submit \(version) again", comment: "kind:title · version card, after a rejection"),
                sentence: String(
                    localized: "\(report.client) read Apple’s message: \(report.summary)", comment: "kind:description · version card, after a rejection"
                ),
                buttons: [again],
                groups: [fixesGroup(report)]
            )
        }
        let title = String(localized: "Apple rejected \(version)", comment: "kind:title · version card")
        if facts.isReadingRejection {
            return OverviewVersionContent(
                steps: steps, title: title,
                sentence: String(localized: "\(facts.client) is reading Apple’s message.", comment: "kind:description · version card, after a rejection"),
                buttons: [store]
            )
        }
        return OverviewVersionContent(
            steps: steps, title: title,
            sentence: String(
                localized: "Paste Apple’s message, and \(facts.client) suggests what to fix.", comment: "kind:description · version card, after a rejection"
            ),
            buttons: [store, OverviewVersionButton(
                id: "paste", title: String(localized: "Paste Message…", comment: "kind:button · version card, after a rejection"),
                action: .pasteMessage, isPrimary: true
            )],
            groups: [alreadyFixedGroup]
        )
    }

    /// Someone who read the message on Apple's site and fixed it there
    /// doesn't need to paste it.
    private var alreadyFixedGroup: OverviewRowGroup {
        OverviewRowGroup(
            id: "fixed", title: String(localized: "Already fixed it?", comment: "kind:group-title · version card, after a rejection"),
            rows: [OverviewRowContent(
                id: "submitAgain", tone: .neutral, lead: .symbol("arrow.uturn.right"),
                title: String(localized: "Submit \(version) again", comment: "kind:title · an Overview row, after a rejection"),
                line: String(localized: "Once you fixed what Apple asked for", comment: "kind:description · an Overview row, after a rejection"),
                action: .submitAgain
            )]
        )
    }

    private func fixesGroup(_ report: RejectionReport) -> OverviewRowGroup {
        OverviewRowGroup(id: "needs", title: Self.needsTitle, rows: report.fixes.map { fix in
            OverviewRowContent(
                id: "fix.\(fix.id)", tone: .ai, lead: .symbol(fix.place.systemImage), title: fix.title, line: fix.line,
                action: fix.place.destination.map(OverviewRowAction.destination) ?? .appStoreConnect
            )
        })
    }

    // MARK: - Approved and out

    var approved: OverviewVersionContent {
        let title = String(localized: "Apple approved \(version)", comment: "kind:title · version card")
        guard facts.phase == .pendingDeveloperRelease else {
            let sentence = facts.releaseDate.map { date in
                String(
                    localized: "Apple releases it on \(date.formatted(date: .abbreviated, time: .shortened)).", comment: "kind:description · version card"
                )
            } ?? String(localized: "Apple is releasing it now.", comment: "kind:description · version card")
            return OverviewVersionContent(steps: OverviewVersionStep.steps(.approved), title: title, sentence: sentence)
        }
        return OverviewVersionContent(
            steps: OverviewVersionStep.steps(.approved), title: title,
            sentence: String(localized: "It isn’t out yet: you chose to release it yourself.", comment: "kind:description · version card"),
            buttons: [OverviewVersionButton(
                id: "release", title: String(localized: "Release \(version)…", comment: "kind:button · version card"),
                action: .release(.releaseNow), isPrimary: true
            )]
        )
    }

    func phased(day: Int, isPaused: Bool) -> OverviewVersionContent {
        let steps = OverviewVersionStep.steps(.live)
        let everyone = OverviewVersionButton(
            id: "releaseAll", title: String(localized: "Release to Everyone"), action: .release(.releaseToEveryone)
        )
        if isPaused {
            return OverviewVersionContent(
                steps: steps,
                title: String(localized: "\(version) is paused on day \(day)", comment: "kind:title · version card, a phased release"),
                sentence: String(
                    localized: "Automatic updates wait. People can still download it from the App Store.",
                    comment: "kind:description · version card, a phased release"
                ),
                buttons: [everyone, OverviewVersionButton(
                    id: "pause", title: String(localized: "Resume"), action: .release(.resume), isPrimary: true
                )]
            )
        }
        let share = PhasedRelease.percentage(day: day)
        return OverviewVersionContent(
            steps: steps,
            title: String(localized: "\(version) is reaching people little by little", comment: "kind:title · version card, a phased release"),
            sentence: String(
                localized: "Day \(day) of \(PhasedRelease.dayCount): \(share)% of automatic updates. Anyone can download it.",
                comment: "kind:description · version card, a phased release"
            ),
            buttons: [
                OverviewVersionButton(
                    id: "pause", title: String(localized: "Pause…", comment: "kind:button · version card, a phased release"), action: .release(.pause)
                ),
                everyone,
            ]
        )
    }

    var live: OverviewVersionContent {
        OverviewVersionContent(
            steps: OverviewVersionStep.steps(.live),
            title: String(localized: "\(version) is on the App Store", comment: "kind:title · version card"),
            sentence: String(localized: "Nothing needs you right now.", comment: "kind:description · version card"),
            buttons: [OverviewVersionButton(id: "newVersion", title: String(localized: "New Version…"), action: .newVersion)]
        )
    }
}
