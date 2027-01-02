//
//  OverviewVersionBuilder+Rows.swift
//  Atlas
//

import Foundation

/// The version card's rows: what Apple needs, what it may reject the
/// version for, and what's entered on Apple's own site.
extension OverviewVersionBuilder {
    static var needsTitle: String {
        String(localized: "Apple needs this", comment: "kind:group-title · version card, what stops the submission")
    }

    // MARK: - Apple needs this

    var needsGroup: OverviewRowGroup? {
        let others = Self.otherBlockers(facts.blockers).filter { $0 != .build(isOneReady: false) }
        let rows = [refusedBuildRow, ageRatingRow, complianceRow].compactMap(\.self) + others.map(row)
        return rows.isEmpty ? nil : OverviewRowGroup(id: "needs", title: Self.needsTitle, rows: rows)
    }

    /// The questions Apple added in the fall of 2026.
    static let newThisFall: Set<AgeRatingQuestion> = [.socialMedia, .sharedLocation, .datingAndRelationships]

    var ageRatingRow: OverviewRowContent? {
        let all = facts.questions.filter(\.isAgeRating)
        guard !all.isEmpty else { return nil }
        let title = AppInformationPage.ageRating.title
        let answered = all.count { facts.answers[$0.id] != nil }
        if answered == all.count { return .done(id: "ageRating", title: title, line: Self.answeredText(all.count)) }
        let isNew = all.allSatisfy { question in
            if case let .ageRating(rating) = question.subject { return Self.newThisFall.contains(rating) }
            return false
        }
        return OverviewRowContent(
            id: "ageRating", tone: .warn, lead: .symbol("questionmark.circle"), title: title,
            line: answered > 0
                ? String(localized: "\(answered) of \(all.count) questions answered", comment: "kind:description · an Overview row, Apple’s questions")
                : facts.ageRatingDeadline?.rowLine(ofAll: all.count) ?? Self.questionsText(all.count, isNew: isNew),
            detail: OverviewRowContent.Detail(
                why: ageRatingWhy(all.count, isNew: isNew),
                next: isNew ? Self.newQuestionsText(all) : String(
                    localized: "One at a time, in plain words.", comment: "kind:description · an open Overview row, Apple’s questions"
                ),
                actionTitle: Self.answerTitle, action: .answerQuestions
            )
        )
    }

    private var complianceRow: OverviewRowContent? {
        let title = AppInformationPage.appCompliance.title
        let all = facts.questions.filter { !$0.isAgeRating }
        let elsewhere = max(complianceCounts.toAnswer - all.count, 0)
        guard let first = all.first else {
            guard elsewhere > 0 else { return nil }
            // A filing number or a license: App Information asks for it.
            return OverviewRowContent(
                id: "appCompliance", tone: .warn, lead: .symbol("checkmark.shield"), title: title,
                line: elsewhere == 1
                    ? String(localized: "1 answer to give in App Information", comment: "kind:description · an Overview row, App Compliance")
                    : String(localized: "\(elsewhere) answers to give in App Information", comment: "kind:description · an Overview row, App Compliance"),
                action: .destination(SubmissionBlocker.appCompliance(toAnswer: elsewhere, toEnter: 0).destination)
            )
        }
        let answered = all.count { facts.answers[$0.id] != nil }
        if answered == all.count { return .done(id: "appCompliance", title: title, line: Self.answeredText(all.count)) }
        let isTrader = first.subject == .compliance(.traderStatus)
        return OverviewRowContent(
            id: "appCompliance", tone: .warn, lead: .symbol("checkmark.shield"), title: title, line: Self.questionsText(all.count, isNew: false),
            detail: OverviewRowContent.Detail(
                why: isTrader
                    ? String(localized: "The EU wants to know whether you sell as a business.", comment: "kind:why · an open Overview row, App Compliance")
                    : first.text,
                next: isTrader
                    ? String(
                        localized: "If you do, your contact details show on \(facts.appName)’s page there.",
                        comment: "kind:description · an open Overview row, App Compliance"
                    )
                    : first.explanation,
                actionTitle: Self.answerTitle, action: .answerQuestions
            )
        )
    }

    private var complianceCounts: (toAnswer: Int, toEnter: Int) {
        for blocker in facts.blockers {
            if case let .appCompliance(toAnswer, toEnter, _) = blocker { return (toAnswer, toEnter) }
        }
        return (0, 0)
    }

    /// App Compliance answers only App Information asks for (a filing, a
    /// license) when nothing else is left: they don't stop App Review, but
    /// the app isn't sold everywhere without them.
    var countriesGroup: OverviewRowGroup? {
        guard facts.questions.isEmpty, let row = complianceRow else { return nil }
        return OverviewRowGroup(
            id: "countries", title: String(localized: "To sell in every country", comment: "kind:group-title · version card, App Compliance answers left"),
            rows: [row]
        )
    }

    /// Answers Apple's API can't take: they stop nothing here, and they're
    /// entered on Apple's own site.
    var elsewhereGroup: OverviewRowGroup? {
        let count = complianceCounts.toEnter
        // While App Compliance still has a question above, that row speaks
        // for it.
        guard count > 0, facts.questions.allSatisfy(\.isAgeRating) else { return nil }
        return OverviewRowGroup(
            id: "elsewhere",
            title: String(localized: "Enter this on Apple’s website", comment: "kind:group-title · version card, answers Apple’s API can’t take"),
            rows: [OverviewRowContent(
                id: "appComplianceEntry", tone: .neutral, lead: .symbol("safari"), title: AppInformationPage.appCompliance.title,
                line: count == 1
                    ? String(localized: "1 answer is ready to copy", comment: "kind:description · an Overview row, App Compliance")
                    : String(localized: "\(count) answers are ready to copy", comment: "kind:description · an Overview row, App Compliance"),
                action: .destination(SubmissionBlocker.appCompliance(toAnswer: 0, toEnter: count).destination)
            )]
        )
    }

    private static var answerTitle: String {
        String(localized: "Answer…", comment: "kind:button · an open Overview row, Apple’s questions")
    }

    private static func answeredText(_ count: Int) -> String {
        count == 1
            ? String(localized: "1 question answered", comment: "kind:done-state · an Overview row, Apple’s questions")
            : String(localized: "\(count) questions answered", comment: "kind:done-state · an Overview row, Apple’s questions")
    }

    private static func questionsText(_ count: Int, isNew: Bool) -> String {
        switch (count, isNew) {
        case (1, false): String(localized: "1 question", comment: "kind:description · an Overview row, Apple’s questions")
        case (1, true): String(localized: "1 question, new from Apple this fall", comment: "kind:description · an Overview row, Apple’s questions")
        case (_, false): String(localized: "\(count) questions", comment: "kind:description · an Overview row, Apple’s questions")
        case (_, true): String(localized: "\(count) questions, new from Apple this fall", comment: "kind:description · an Overview row, Apple’s questions")
        }
    }

    /// What the new questions are about, only those still asked.
    private static func newQuestionsText(_ questions: [OverviewQuestion]) -> String {
        questions.contains { $0.subject == .ageRating(.socialMedia) }
            ? String(localized: "About social feeds, location and dating. Yes or no is enough.", comment: "kind:description · an open Overview row")
            : String(localized: "About location and dating. Yes or no is enough.", comment: "kind:description · an open Overview row")
    }

    private func ageRatingWhy(_ count: Int, isNew: Bool) -> String {
        // Every question left has Apple's date: it holds without an update
        // too.
        if let due = facts.ageRatingDeadline, due.count == count { return due.why }
        guard isNew else {
            return String(localized: "Apple won’t accept a version until each one has an answer.", comment: "kind:why · an open Overview row, Age Rating")
        }
        return count == 1
            ? String(
                localized: "Apple added 1 question this fall and won’t accept an update without it.", comment: "kind:why · an open Overview row, Age Rating"
            )
            : String(
                localized: "Apple added \(count) questions this fall and won’t accept an update without them.",
                comment: "kind:why · an open Overview row, Age Rating"
            )
    }

    // MARK: - The other blockers

    /// What's New an assistant already wrote is read in the Submit sheet;
    /// everything else has its own place.
    func row(_ blocker: SubmissionBlocker) -> OverviewRowContent {
        guard case let .whatsNew(missing) = blocker, let writer = facts.whatsNewWriter else { return Self.row(blocker) }
        return OverviewRowContent(
            id: blocker.id, tone: .warn, lead: .symbol("text.badge.plus"),
            title: missing.count == 1
                ? String(localized: "What’s New in \(missing[0].name)", comment: "kind:sheet-title · Submit sheet, a language without it")
                : String(localized: "What’s New in \(ReviewText.languages(missing.count))", comment: "kind:title · an Overview row, 3 languages"),
            line: Self.whatsNewLine(writer: writer, count: missing.count),
            action: .submit(.version)
        )
    }

    /// Who wrote What's New, and what to do with it.
    private static func whatsNewLine(writer: String, count: Int) -> String {
        switch (SampleStage.isOrigin(writer), count) {
        case (true, 1):
            String(localized: "One comes with the sample. Read it before you accept", comment: "kind:description · an Overview row, a suggested What’s New")
        case (true, _):
            String(localized: "They come with the sample. Read them before you accept", comment: "kind:description · an Overview row, suggested What’s New")
        case (false, 1):
            String(localized: "Written by \(writer). Read it before you accept", comment: "kind:description · an Overview row, a suggested What’s New")
        default:
            String(localized: "Written by \(writer). Read them before you accept", comment: "kind:description · an Overview row, suggested What’s New")
        }
    }

    func fixButton(_ blocker: SubmissionBlocker) -> OverviewVersionButton {
        guard case .whatsNew = blocker, facts.whatsNewWriter != nil else { return Self.button(for: blocker) }
        return OverviewVersionButton(
            id: "fix", title: String(localized: "Read and Submit…", comment: "kind:button · version card, What’s New an assistant wrote"),
            action: .submit(.version), isPrimary: true
        )
    }

    /// The only thing left is already written.
    func writtenSentence(_ blocker: SubmissionBlocker) -> String? {
        guard case .whatsNew = blocker, let writer = facts.whatsNewWriter else { return nil }
        if SampleStage.isOrigin(writer) {
            return String(
                localized: "Apple needs it in every language. One is ready to read.", comment: "kind:description · version card, only What’s New left"
            )
        }
        return String(
            localized: "Apple needs it in every language. \(writer) already wrote it.", comment: "kind:description · version card, only What’s New left"
        )
    }

    /// Each belongs to a section or to the Submit sheet, so the row goes
    /// there.
    static func row(_ blocker: SubmissionBlocker) -> OverviewRowContent {
        let words = words(for: blocker)
        return OverviewRowContent(
            id: blocker.id, tone: .warn, lead: .symbol(words.symbol), title: words.title, line: words.line, action: .destination(blocker.destination)
        )
    }

    private static func words(for blocker: SubmissionBlocker) -> (symbol: String, title: String, line: String) {
        switch blocker {
        case .build:
            (
                "shippingbox", String(localized: "Choose a build", comment: "kind:title · an Overview row"),
                String(localized: "Apple finished processing one", comment: "kind:description · an Overview row, a build to choose")
            )
        case let .whatsNew(missing):
            (
                "text.badge.plus", String(localized: "Write What’s New", comment: "kind:title · an Overview row"),
                missing.count == 1
                    ? String(localized: "\(missing[0].name) has none", comment: "kind:description · an Overview row, What’s New or screenshots missing in a language")
                    : String(localized: "\(missing.count) languages have none", comment: "kind:description · an Overview row, What’s New missing")
            )
        case .encryption:
            (
                "lock", String(localized: "Answer the encryption question", comment: "kind:title · an Overview row"),
                String(localized: "Apple asks it with each build", comment: "kind:description · an Overview row, encryption")
            )
        case .reviewInformation:
            (
                "person.crop.circle.badge.questionmark",
                String(localized: "Tell Apple how to reach you", comment: "kind:title · an Overview row, App Review information"),
                String(localized: "A contact, and a demo account if people sign in", comment: "kind:description · an Overview row, App Review information")
            )
        case let .screenshots(primary, display):
            (
                "photo.on.rectangle",
                display == .iPhone
                    ? String(localized: "Add screenshots", comment: "kind:title · an Overview row")
                    : String(localized: "Add \(display.title) screenshots", comment: "kind:title · an Overview row, a device"),
                String(localized: "\(primary.name) has none", comment: "kind:description · an Overview row, What’s New or screenshots missing in a language")
            )
        case .ageRating:
            ("questionmark.circle", AppInformationPage.ageRating.title, blocker.phrase)
        case .appCompliance:
            ("checkmark.shield", AppInformationPage.appCompliance.title, blocker.phrase)
        }
    }

    /// The card's title when this is the only thing left.
    static func title(for blocker: SubmissionBlocker, version: String) -> String {
        switch blocker {
        case .build: String(localized: "Choose a build to submit \(version)", comment: "kind:title · version card, one thing left")
        case let .whatsNew(missing) where missing.count == 1:
            String(localized: "Add What’s New in \(missing[0].name) to submit \(version)", comment: "kind:title · version card, one thing left")
        case .whatsNew: String(localized: "Write What’s New to submit \(version)", comment: "kind:title · version card, one thing left")
        case .encryption: String(localized: "Answer 1 question to submit \(version)", comment: "kind:title · version card")
        case .reviewInformation:
            String(localized: "Tell Apple how to reach you to submit \(version)", comment: "kind:title · version card, one thing left")
        case .screenshots(_, .iPhone): String(localized: "Add screenshots to submit \(version)", comment: "kind:title · version card, one thing left")
        case let .screenshots(_, display):
            String(localized: "Add \(display.title) screenshots to submit \(version)", comment: "kind:title · version card, one thing left: a device, then a version")
        case .ageRating, .appCompliance: String(localized: "1 thing left before you submit \(version)", comment: "kind:title · version card")
        }
    }

    static func button(for blocker: SubmissionBlocker) -> OverviewVersionButton {
        let title = switch blocker {
        case .build: String(localized: "Choose Build…", comment: "kind:button · version card")
        case .encryption: String(localized: "Answer 1 Question…", comment: "kind:button · version card")
        case .whatsNew: String(localized: "Open Store Page", comment: "kind:button · version card")
        case .screenshots: String(localized: "Open Screenshots", comment: "kind:button · version card")
        case .reviewInformation, .ageRating, .appCompliance: String(localized: "Open App Information", comment: "kind:button · version card")
        }
        return OverviewVersionButton(id: "fix", title: title, action: .open(blocker.destination), isPrimary: true)
    }

    // MARK: - Apple may reject it for this

    /// Risks before "Show N More": what's likely to be rejected comes first.
    static let usualRiskCount = 4

    var risksGroup: OverviewRowGroup? {
        guard !facts.risks.isEmpty else { return nil }
        let words = OverviewRiskText(
            version: version, checkedAt: facts.risksCheckedAt, primaryLocale: facts.primaryLocale, primaryNamesVersion: facts.primaryNamesVersion,
            appName: facts.appName
        )
        return OverviewRowGroup(
            id: "risks",
            title: String(localized: "Apple may reject \(version) for this", comment: "kind:group-title · version card, what may be rejected"),
            rows: facts.risks.map { words.row($0) } + facts.fixed, shownCount: Self.usualRiskCount
        )
    }
}
