//
//  SubmitListBuilder.swift
//  Atlas
//

import Foundation

/// Makes the Submit sheet's list from its facts, one case of README-DS
/// §21's "When" table at a time.
struct SubmitListBuilder {
    let facts: SubmitFacts

    /// Up to this many, one "Ready" group instead of one for each kind.
    static let shortList = 3

    var content: SubmitContent {
        SubmitContent(
            title: title, sentence: sentence, caution: .risks(facts), groups: groups.filter { !$0.rows.isEmpty }, note: note, footer: footer, buttons: buttons,
            goingTotal: goingTotal
        )
    }

    // MARK: - What's where

    private var problems: [ReviewItem] {
        facts.items.filter { facts.problem(of: $0) != nil && (facts.fits($0) || !$0.needsVersion) }
    }

    /// Everything without a problem, checked or not.
    private var fine: [ReviewItem] { facts.items.filter { facts.problem(of: $0) == nil } }
    private var fitting: [ReviewItem] { fine.filter(facts.fits) }
    /// What has to go with a version that isn't going now.
    private var waitingForVersion: [ReviewItem] {
        facts.items.filter { !facts.fits($0) && $0.needsVersion }
    }

    private var bothTaken: Bool { facts.withVersion != nil && facts.withoutVersion != nil }

    /// The version stays in the list with its checkbox when it could go,
    /// also once it's unchecked.
    private var showsVersion: Bool { facts.canVersionGo }

    private var isEmpty: Bool { fitting.isEmpty && !showsVersion }

    // MARK: - Words

    private var version: String { facts.version?.string ?? "" }

    private var title: String {
        if facts.place == .none, !showsVersion, facts.withoutVersion != nil {
            return String(localized: "Next in line", comment: "kind:title · Submit sheet, Apple has all it takes")
        }
        guard isEmpty else { return String(localized: "Ready to submit", comment: "kind:title · Submit sheet") }
        return facts.items.isEmpty && facts.version == nil && facts.draft == nil
            ? String(localized: "Nothing to submit", comment: "kind:title · Submit sheet")
            : String(localized: "Not ready yet", comment: "kind:title · Submit sheet, nothing can go")
    }

    private var sentence: String {
        if facts.place == .none, !showsVersion, facts.withoutVersion != nil {
            return bothTaken
                ? String(localized: "Apple already has two reviews. New things wait here.", comment: "kind:description · Submit sheet")
                : String(localized: "Apple already has a review without a version. New things wait here.", comment: "kind:description · Submit sheet")
        }
        guard !isEmpty else { return emptySentence }
        if !problems.isEmpty {
            let going = fitting.count + (showsVersion ? 1 : 0)
            return problems.count == 1
                ? String(localized: "\(going) can go now. 1 needs something first.", comment: "kind:description · Submit sheet, how many can go")
                : String(localized: "\(going) can go now. \(problems.count) need something first.", comment: "kind:description · Submit sheet, how many can go")
        }
        if let sent = facts.withVersion {
            return String(
                localized: "\(versionString(of: sent)) is already with Apple. The rest can go in a second review.",
                comment: "kind:description · Submit sheet, 1.4"
            )
        }
        if facts.place == .withoutVersion, !showsVersion {
            return String(localized: "These can go without a new version.", comment: "kind:description · Submit sheet")
        }
        if facts.withoutVersion != nil {
            return String(localized: "These can go in a second review, with \(version).", comment: "kind:description · Submit sheet, 1.4")
        }
        return facts.items.isEmpty
            ? String(localized: "Apple reviews it first, then people get it.", comment: "kind:description · Submit sheet, only the version")
            : String(localized: "Everything here can go to Apple in one review.", comment: "kind:description · Submit sheet")
    }

    private var emptySentence: String {
        if facts.hasUnread {
            return String(localized: "Atlas couldn’t read everything from App Store Connect. Try again.", comment: "kind:description · Submit sheet")
        }
        if facts.version != nil, facts.version?.problem != nil {
            return String(localized: "\(version) needs something first.", comment: "kind:description · Submit sheet, 1.4")
        }
        if facts.items.isEmpty, let draft = facts.draft {
            return String(localized: "\(draft) needs something first.", comment: "kind:description · Submit sheet, 1.4")
        }
        return facts.items.isEmpty
            ? String(localized: "Everything you have is on the App Store or with Apple.", comment: "kind:description · Submit sheet")
            : String(localized: "These need something first.", comment: "kind:description · Submit sheet")
    }

    private func versionString(of submission: VersionSubmission) -> String {
        submission.items.first { $0.part.kind == .version }?.name ?? version
    }

    /// Said when a checkbox changes.
    private var goingTotal: String {
        facts.goingCount == 1
            ? String(localized: "1 selected", comment: "kind:accessibility-label · Submit sheet, how many go, said after a checkbox changes")
            : String(localized: "\(facts.goingCount) selected", comment: "kind:accessibility-label · Submit sheet, how many go, said after a checkbox changes")
    }

    // MARK: - Groups

    private var groups: [SubmitGroup] {
        var groups = [sentFirst, withApple, needsSomething]
        if facts.place != .none || showsVersion { groups += readyGroups }
        if facts.place == .none, facts.withoutVersion != nil {
            groups.append(SubmitGroup(
                id: "waiting", title: String(localized: "Waiting for a place", comment: "kind:title · a group of the Submit sheet"),
                rows: fine.filter { !$0.needsVersion }.map(waitingRow)
            ))
        }
        groups.append(notInThisOne)
        if facts.place == .withVersion, let version = facts.version { groups.append(release(version)) }
        return groups
    }

    private var sentFirst: SubmitGroup {
        guard let waiting = facts.sentFirst, waiting.count > 0, !isEmpty else { return SubmitGroup(id: "sentFirst", rows: []) }
        return SubmitGroup(id: "sentFirst", title: String(localized: "Sent first", comment: "kind:title · a group of the Submit sheet"), rows: [
            SubmitRow(
                id: "sentFirst", lead: .symbol("arrow.up.circle"), title: waiting.title,
                lines: [SubmitRow.Line(text: waiting.line(version: facts.isVersionGoing ? version : nil))],
                button: SubmitRow.Button(
                    title: waiting.count == 1
                        ? String(localized: "Read It…", comment: "kind:button · Submit sheet, opens Review & Push on 1 change")
                        : String(localized: "Read Them…", comment: "kind:button · Submit sheet, opens Review & Push"),
                    action: .readChanges, isLink: true
                )
            ),
        ])
    }

    private var withApple: SubmitGroup {
        SubmitGroup(
            id: "withApple", title: String(localized: "With Apple now", comment: "kind:title · a group of the Submit sheet"),
            rows: [facts.withVersion, facts.withoutVersion].compactMap(\.self).map(SubmitSentRow(facts: facts).row)
        )
    }

    private var needsSomething: SubmitGroup {
        SubmitGroup(
            id: "problems", title: String(localized: "Needs something first", comment: "kind:title · a group of the Submit sheet"),
            rows: problems.map(problemRow)
        )
    }

    private var readyGroups: [SubmitGroup] {
        let versionRow = showsVersion ? facts.version.map { [row($0)] } ?? [] : []
        let count = versionRow.count + fitting.count
        let isWithoutVersion = facts.withVersion != nil
        guard count > Self.shortList, problems.isEmpty, !isWithoutVersion, facts.withoutVersion == nil, showsVersion else {
            let title = isWithoutVersion
                ? String(localized: "Ready, without a version", comment: "kind:title · a group of the Submit sheet")
                : String(localized: "Ready", comment: "kind:title · a group of the Submit sheet")
            return [SubmitGroup(id: "ready", title: title, rows: versionRow + fitting.map(row))]
        }
        return [
            SubmitGroup(id: "version", title: String(localized: "Version", comment: "kind:title · a group of the Submit sheet"), rows: versionRow),
            SubmitGroup(
                id: "purchases", title: String(localized: "Purchases", comment: "kind:title · a group of the Submit sheet"),
                rows: fitting.filter { $0.group == .purchases }.map(row)
            ),
            SubmitGroup(
                id: "pages", title: String(localized: "Pages and events", comment: "kind:title · a group of the Submit sheet"),
                rows: fitting.filter { $0.group == .pagesAndEvents }.map(row)
            ),
        ]
    }

    static func finishTitle(_ version: String) -> String {
        String(localized: "Finish \(version)", comment: "kind:button · Submit sheet and Overview, 1.4")
    }

    /// The version while it needs something, and what only goes with it.
    private var notInThisOne: SubmitGroup {
        var rows: [SubmitRow] = []
        if let version = facts.version, !showsVersion, facts.withVersion == nil, let problem = version.problem {
            rows.append(SubmitRow(
                id: version.itemID, lead: .checkbox(isOn: false, isEnabled: false), title: facts.versionName(version.string),
                lines: [SubmitRow.Line(text: problem.text, tone: .warning)],
                button: SubmitRow.Button(title: Self.finishTitle(version.string), action: .finishVersion)
            ))
        }
        if let draft = facts.draft, facts.version == nil {
            rows.append(SubmitRow(
                id: "draft", lead: .checkbox(isOn: false, isEnabled: false), title: facts.versionName(draft),
                lines: [SubmitRow.Line(
                    text: String(
                        localized: "It isn’t in App Store Connect yet. Push it first.", comment: "kind:description · Submit sheet, a version only in Atlas"
                    ),
                    tone: .warning
                )],
                button: SubmitRow.Button(title: Self.finishTitle(draft), action: .fix(.section(.storePage, .editNextVersion)))
            ))
        }
        rows += waitingForVersion.map { item in
            SubmitRow(
                id: item.id, lead: .checkbox(isOn: false, isEnabled: false), title: item.name, tag: SubmitRow.Tag(text: item.changeTitle),
                lines: [SubmitRow.Line(text: item.needsVersionReason ?? item.facts)]
            )
        }
        return SubmitGroup(id: "notInThisOne", title: String(localized: "Not in this one", comment: "kind:title · a group of the Submit sheet"), rows: rows)
    }

    private func release(_ version: SubmitFacts.Version) -> SubmitGroup {
        SubmitGroup(id: "release", rows: [
            SubmitRow(
                id: "release", lead: .none,
                title: String(localized: "When Apple approves it", comment: "kind:label · Submit sheet, how the version is released"),
                lines: [SubmitRow.Line(text: version.release)],
                button: SubmitRow.Button(title: String(localized: "Change…", comment: "kind:button · Submit sheet"), action: .changeRelease)
            ),
        ])
    }

    // MARK: - Rows

    private static var staysHere: SubmitRow.Line {
        SubmitRow.Line(text: String(localized: "Stays here. You can submit it later.", comment: "kind:description · Submit sheet, an unchecked row"))
    }

    private func row(_ version: SubmitFacts.Version) -> SubmitRow {
        let build = version.build.map { String(localized: "build \($0)", comment: "kind:label · after a version, Lumen 1.4 · build 212") }
        return SubmitRow(
            id: version.itemID, lead: .checkbox(isOn: facts.isVersionGoing, isEnabled: true),
            title: [facts.versionName(version.string), build].compactMap(\.self).joined(separator: " · "),
            lines: [SubmitRow.Line(text: version.line)] + (facts.isVersionGoing ? [] : [Self.staysHere]),
            button: SubmitRow.Button(title: String(localized: "Change Build…", comment: "kind:button · Submit sheet"), action: .changeBuild, isLink: true)
        )
    }

    private func row(_ item: ReviewItem) -> SubmitRow {
        let isGoing = facts.isGoing(item)
        var lines = [SubmitRow.Line(text: item.facts)]
        if let caution = item.caution { lines.append(SubmitRow.Line(text: caution, tone: .warning)) }
        if !isGoing { lines.append(Self.staysHere) }
        return SubmitRow(
            id: item.id, lead: .checkbox(isOn: isGoing, isEnabled: true), title: item.name, tag: SubmitRow.Tag(text: item.changeTitle), lines: lines
        )
    }

    /// Locked until it's fixed; what App Store Connect refused can be tried
    /// again once the person checks it.
    private func problemRow(_ item: ReviewItem) -> SubmitRow {
        let button = item.problem.flatMap { problem in
            problem.destination.map { SubmitRow.Button(title: problem.fixTitle ?? Self.fix, action: .fix($0)) }
        } ?? SubmitRow.Button(title: Self.fix, action: .fix(item.home))
        return SubmitRow(
            id: item.id, lead: .checkbox(isOn: false, isEnabled: item.problem == nil), title: item.name, tag: SubmitRow.Tag(text: item.changeTitle),
            lines: [SubmitRow.Line(text: facts.problem(of: item) ?? "", tone: .warning)], button: button
        )
    }

    private static var fix: String { String(localized: "Fix…", comment: "kind:button · Submit sheet, opens what stops an item") }

    private func waitingRow(_ item: ReviewItem) -> SubmitRow {
        let when = bothTaken
            ? String(localized: "Can go when one of the two ends.", comment: "kind:description · Submit sheet, Apple has two reviews")
            : String(localized: "Can go when that one ends, or with a new version.", comment: "kind:description · Submit sheet, Apple has a review")
        return SubmitRow(
            id: item.id, lead: .checkbox(isOn: false, isEnabled: false), title: item.name, tag: SubmitRow.Tag(text: item.changeTitle),
            lines: [SubmitRow.Line(text: item.facts), SubmitRow.Line(text: when)]
        )
    }

    // MARK: - Note and footer

    private var note: SubmitNote? {
        guard facts.goingCount > 0 else { return nil }
        if facts.withVersion != nil || (facts.withoutVersion != nil && facts.isVersionGoing) {
            return SubmitNote(
                title: String(localized: "Two reviews at most", comment: "kind:title · Submit sheet’s note"),
                text: String(
                    localized: "Apple takes one with a version and one without, for each platform. After this one, both are taken.",
                    comment: "kind:description · Submit sheet’s note"
                )
            )
        }
        if facts.place == .withoutVersion, let live = facts.liveVersion {
            return SubmitNote(
                title: String(localized: "Checked against \(live)", comment: "kind:title · Submit sheet’s note, the version on the App Store"),
                text: facts.version.map {
                    String(
                        localized: "Apple tries these on the version people have now. \($0.string) can go later, in its own review.",
                        comment: "kind:description · Submit sheet’s note, 1.4"
                    )
                } ?? String(localized: "Apple tries these on the version people have now.", comment: "kind:description · Submit sheet’s note")
            )
        }
        return facts.goingCount > 1 ? .oneAnswer(facts.goingCount) : nil
    }

    private var footer: String {
        if bothTaken { return String(localized: "Atlas tells you when one ends.", comment: "kind:description · Submit sheet’s footer") }
        if facts.place == .none, facts.withoutVersion != nil {
            return String(localized: "Atlas tells you when it ends.", comment: "kind:description · Submit sheet’s footer")
        }
        guard facts.goingCount > 0 else { return "" }
        switch problems.count {
        case 0: break
        case 1: return String(localized: "\(problems[0].name) can go later.", comment: "kind:description · Submit sheet’s footer, an item with a problem")
        default: return String(localized: "\(problems.count) others can go later.", comment: "kind:description · Submit sheet’s footer, items with a problem")
        }
        return facts.withVersion != nil || facts.withoutVersion != nil
            ? String(localized: "Apple may answer them in any order.", comment: "kind:description · Submit sheet’s footer, two reviews")
            : SubmitContent.usualAnswer
    }

    private var buttons: [SubmitButton] {
        guard !isEmpty else {
            return [SubmitContent.closeButton(String(localized: "Done"), isPrimary: true)]
        }
        let title = facts.goingCount == 0
            ? String(localized: "Submit for Review", comment: "kind:button · Submit sheet, nothing checked")
            : String(localized: "Submit \(facts.goingCount) for Review", comment: "kind:button · Submit sheet, how many go")
        return [
            SubmitContent.closeButton(String(localized: "Cancel"), isPrimary: false),
            SubmitButton(id: "submit", title: title, role: .primary, action: .submit, isEnabled: facts.goingCount > 0),
        ]
    }
}
