//
//  SubmitInsideBuilder.swift
//  Atlas
//

import Foundation

/// Makes "With Apple now" for one review: what's in it, what Apple said of
/// each, and what can be done. A rejected item comes first.
struct SubmitInsideBuilder {
    let facts: SubmitFacts
    let submission: VersionSubmission

    var content: SubmitContent {
        rejected.isEmpty ? waitingContent : rejectedContent
    }

    private var items: [ReviewSubmissionItem] { facts.shownItems(of: submission) }
    private var rejected: [ReviewSubmissionItem] { items.filter { $0.state == .rejected } }
    private var others: [ReviewSubmissionItem] { items.filter { $0.state != .rejected } }
    private var allOthersAccepted: Bool { !others.contains { $0.state != .accepted && $0.state != .approved } }

    // MARK: - Waiting

    private var waitingContent: SubmitContent {
        var buttons = [SubmitContent.closeButton(String(localized: "Done"), isPrimary: true)]
        if submission.canCancel {
            buttons.insert(SubmitButton(
                id: "cancelSubmission", title: String(localized: "Cancel Submission…"), role: .destructive, action: .cancelSubmission(submission.id)
            ), at: 0)
        }
        return SubmitContent(
            title: String(localized: "With Apple now", comment: "kind:title · Submit sheet, what’s inside a review"),
            sentence: waitingSentence,
            groups: [SubmitGroup(id: "inside", rows: items.map(waitingRow))].filter { !$0.rows.isEmpty },
            note: items.count > 1 ? .oneAnswer(items.count) : nil,
            footer: submission.isCanceling ? "" : SubmitContent.usualAnswer,
            buttons: buttons
        )
    }

    private var waitingSentence: String {
        if submission.isCanceling {
            return String(localized: "Apple is taking it out of review. That can take a few minutes.", comment: "kind:description · Submit sheet")
        }
        if facts.justSentID == submission.id { return String(localized: "Sent a moment ago.", comment: "kind:description · Submit sheet") }
        let sent = SubmitSentRow.sent(submission, now: facts.now)
        return submission.isInReview
            ? String(localized: "\(sent). Apple is looking at it.", comment: "kind:description · Submit sheet, after “Sent Nov 16”")
            : "\(sent)."
    }

    private func waitingRow(_ item: ReviewSubmissionItem) -> SubmitRow {
        let isAccepted = item.state == .accepted || item.state == .approved
        return SubmitRow(
            id: "item.\(item.id)", lead: .symbol(isAccepted ? "checkmark.circle" : "clock"), title: title(of: item),
            tag: kind(of: item),
            state: isAccepted ? SubmitRow.Tag(text: String(localized: "Accepted"), style: .withApple) : SubmitSentRow.state(of: submission)
        )
    }

    /// What it is; the version's name already says so.
    private func kind(of item: ReviewSubmissionItem) -> SubmitRow.Tag? {
        item.part.kind == .version ? nil : SubmitRow.Tag(text: Self.kindTitle(item.part.kind))
    }

    static func kindTitle(_ kind: ReviewItemKind) -> String {
        switch kind {
        case .version: String(localized: "Version", comment: "kind:label · what something in a review is")
        case .subscriptionGroup: String(localized: "Subscription group", comment: "kind:label · what something in a review is")
        case .subscription: String(localized: "Subscription", comment: "kind:label · a purchase’s type, in the Submit sheet")
        case .inAppPurchase: String(localized: "In-app purchase", comment: "kind:label · what something in a review is")
        case .productPage: String(localized: "Product page", comment: "kind:badge · a custom product page, in the Submit sheet")
        case .event: String(localized: "In-App Event", comment: "kind:badge · an event, in the Submit sheet")
        case .pageTest: String(localized: "Page test", comment: "kind:badge · a product page test, in the Submit sheet")
        case .retentionMessage: String(localized: "Retention message", comment: "kind:badge · a retention message, in the Submit sheet")
        case .image, .video: String(localized: "Artwork", comment: "kind:badge · header and search artwork, in the Submit sheet")
        case .other: String(localized: "Outside Atlas", comment: "kind:badge · put in the review outside Atlas, in the Submit sheet")
        }
    }

    private func title(of item: ReviewSubmissionItem) -> String { facts.name(of: item) }

    // MARK: - Rejected

    private var rejectedContent: SubmitContent {
        let first = rejected[0]
        return SubmitContent(
            title: rejectedTitle, sentence: rejectedSentence,
            groups: [
                SubmitGroup(
                    id: "rejected", title: String(localized: "Rejected"), rows: rejected.map(rejectedRow)
                ),
                SubmitGroup(
                    id: "waiting", title: String(localized: "Waiting", comment: "kind:title · a group of the Submit sheet, held by a rejected item"),
                    rows: others.map(heldRow)
                ),
            ].filter { !$0.rows.isEmpty },
            note: hurry ?? message,
            footer: String(localized: "Nothing new can join this review.", comment: "kind:description · Submit sheet’s footer"),
            buttons: [
                SubmitContent.closeButton(String(localized: "Close"), isPrimary: false),
                SubmitButton(
                    id: "submitAgain", title: String(localized: "Submit Again"), role: .secondary, action: .submitAgain(submission.id)
                ),
                SubmitButton(id: "fix", title: Self.fixTitle(title(of: first)), role: .primary, action: .fix(Self.home(of: first, name: title(of: first)))),
            ]
        )
    }

    /// "Fix Mood Calendar…", on the Overview too.
    static func fixTitle(_ name: String) -> String {
        String(localized: "Fix \(name)…", comment: "kind:button · opens what Apple rejected, by its name")
    }

    /// The page it's fixed on.
    static func home(of item: ReviewSubmissionItem, name: String) -> SubmissionBlocker.Destination {
        ReviewItem(kind: item.part.kind, ownerID: item.part.resourceID, parts: [item.part], name: name, change: .outside, facts: "").home
    }

    private var rejectedTitle: String {
        items.count == 1
            ? String(localized: "Apple rejected \(title(of: rejected[0]))", comment: "kind:title · Submit sheet and Overview, by its name")
            : String(localized: "Apple rejected \(rejected.count) of \(items.count)", comment: "kind:title · Submit sheet, 1 of 5")
    }

    private var rejectedSentence: String {
        switch others.count {
        case 0:
            String(localized: "Fix it, then submit it again.", comment: "kind:description · Submit sheet, nothing else in the review")
        case 1 where allOthersAccepted:
            String(localized: "The other one was accepted, but can’t go out until this is solved.", comment: "kind:description · Submit sheet")
        case 1:
            String(localized: "The other one waits until this is solved.", comment: "kind:description · Submit sheet")
        case _ where allOthersAccepted:
            String(localized: "The other \(others.count) were accepted, but can’t go out until this is solved.", comment: "kind:description · Submit sheet")
        default:
            String(localized: "The other \(others.count) wait until this is solved.", comment: "kind:description · Submit sheet")
        }
    }

    /// Apple's API never says why: the message is in App Store Connect, so
    /// the row says only what it is.
    private func rejectedRow(_ item: ReviewSubmissionItem) -> SubmitRow {
        let takesOut = rejected.count > 1 && canTakeOut(item)
        if item.part.kind == .version, let build = facts.resubmitBuild {
            return SubmitRow(
                id: "item.\(item.id)", lead: .symbol("exclamationmark.triangle"), title: title(of: item),
                state: SubmitRow.Tag(text: String(localized: "Rejected"), style: .rejected),
                lines: [SubmitRow.Line(text: String(
                    localized: "Submit Again sends build \(build).", comment: "kind:description · Submit sheet, a rejected version, build 213"
                ))],
                button: SubmitRow.Button(title: String(localized: "Change Build…", comment: "kind:button · Submit sheet"), action: .changeBuild, isLink: true)
            )
        }
        return SubmitRow(
            id: "item.\(item.id)", lead: .symbol("exclamationmark.triangle"), title: title(of: item),
            tag: kind(of: item), state: SubmitRow.Tag(text: String(localized: "Rejected"), style: .rejected),
            lines: [SubmitRow.Line(text: reason(of: item))],
            button: takesOut ? SubmitRow.Button(title: Self.takeOutTitle, action: .askTakeOut(submission.id, item.id)) : readMessage
        )
    }

    /// Where Apple's reason is; in the Sample App, the made-up message is
    /// about the version.
    private func reason(of item: ReviewSubmissionItem) -> String {
        guard let sampleMessage = facts.sampleMessage else {
            return String(localized: "Apple’s reason is in its message.", comment: "kind:description · Submit sheet, a rejected item")
        }
        return item.part.kind == .version ? sampleMessage : SampleText.reasonInYourApp
    }

    private func heldRow(_ item: ReviewSubmissionItem) -> SubmitRow {
        let isAccepted = item.state == .accepted || item.state == .approved
        let name = title(of: rejected[0])
        let line = switch (isAccepted, rejected.count) {
        case (true, 1): String(localized: "Accepted. Waits for \(name).", comment: "kind:description · Submit sheet, held by the rejected item it names")
        case (true, _): String(localized: "Accepted. Waits for the others.", comment: "kind:description · Submit sheet, held by rejected items")
        case (false, 1): String(localized: "Waits for \(name).", comment: "kind:description · Submit sheet, held by the rejected item it names")
        case (false, _): String(localized: "Waits for the others.", comment: "kind:description · Submit sheet, held by rejected items")
        }
        return SubmitRow(
            id: "item.\(item.id)", lead: .symbol("clock"), title: title(of: item),
            tag: kind(of: item), lines: [SubmitRow.Line(text: line)]
        )
    }

    /// Nil in the Sample App, which App Store Connect doesn't have.
    private var readMessage: SubmitRow.Button? {
        guard facts.sampleMessage == nil else { return nil }
        return SubmitRow.Button(
            title: String(localized: "Read the Message", comment: "kind:button · opens App Store Connect on Apple’s words"),
            action: .readMessage, isLink: true
        )
    }

    private static var takeOutTitle: String {
        String(localized: "Take It Out…", comment: "kind:button · Submit sheet, takes a rejected item out of the review")
    }

    /// The version is what the review is for; the rest can leave it.
    private func canTakeOut(_ item: ReviewSubmissionItem) -> Bool {
        item.part.kind != .version && !others.isEmpty
    }

    /// The version's row has its build, so Apple's message is under it: where
    /// it is, or in the Sample App the made-up one.
    private var message: SubmitNote? {
        guard facts.resubmitBuild != nil, rejected.contains(where: { $0.part.kind == .version }) else { return nil }
        return SubmitNote(
            title: String(localized: "What Apple wrote", comment: "kind:title · Submit sheet’s note, a rejected version"),
            text: facts.sampleMessage
                ?? String(localized: "It’s in App Store Connect, under App Review.", comment: "kind:description · Submit sheet’s note, a rejected version"),
            button: readMessage
        )
    }

    private var hurry: SubmitNote? {
        guard let first = rejected.first, rejected.count == 1, canTakeOut(first) else { return nil }
        let name = title(of: first)
        return SubmitNote(
            title: String(localized: "In a hurry?", comment: "kind:title · Submit sheet’s note, a rejected item"),
            text: allOthersAccepted
                ? String(
                    localized: "Take \(name) out and the rest is approved. You can send it again later.",
                    comment: "kind:description · Submit sheet’s note, a rejected item"
                )
                : String(
                    localized: "Take \(name) out and the rest goes on. You can send it again later.",
                    comment: "kind:description · Submit sheet’s note, a rejected item"
                ),
            button: SubmitRow.Button(title: Self.takeOutTitle, action: .askTakeOut(submission.id, first.id))
        )
    }
}
