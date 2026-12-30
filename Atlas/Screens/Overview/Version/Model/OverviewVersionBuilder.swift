//
//  OverviewVersionBuilder.swift
//  Atlas
//

import Foundation

/// Writes the version card (README-DS §19): the title is the one thing to
/// do, the sentence what it means for people.
struct OverviewVersionBuilder {
    var facts: OverviewVersionFacts

    var version: String { facts.version }

    func content() -> OverviewVersionContent {
        var content = facts.phase == .prepare ? prepare : withDueAnswers(submitted)
        content.version = version
        return content
    }

    private var submitted: OverviewVersionContent {
        switch facts.phase {
        case .prepare: prepare
        case .waitingForReview, .inReview: inReview
        case .rejected: rejected
        case .accepted: accepted
        case .pendingDeveloperRelease, .pendingAppleRelease: approved
        case let .phased(day, isPaused): phased(day: day, isPaused: isPaused)
        case .live: live
        }
    }

    // MARK: - Before submitting

    /// What stops the submission, the questions aside: they have their own
    /// title and sheet.
    static func otherBlockers(_ blockers: [SubmissionBlocker]) -> [SubmissionBlocker] {
        blockers.filter { blocker in
            switch blocker {
            case .ageRating, .appCompliance: false
            default: true
            }
        }
    }

    private var prepare: OverviewVersionContent {
        if facts.isOnlyHere { return withDueAnswers(onlyHere) }
        if facts.blockers.contains(.build(isOneReady: false)) { return needsBuild }
        let questions = facts.openQuestions.count
        let others = Self.otherBlockers(facts.blockers)
        if questions > 0 || !others.isEmpty { return blocked(questions: questions, others: others) }
        // Every question has an answer that isn't saved yet: the button
        // goes back to check them.
        if !facts.questions.isEmpty { return answersToSave }
        if !facts.risks.isEmpty { return risky }
        return ready
    }

    private func blocked(questions: Int, others: [SubmissionBlocker]) -> OverviewVersionContent {
        let title = others.isEmpty && !facts.answers.isEmpty
            ? moreQuestionsTitle(questions)
            : Self.waitingTitle(version: version, questions: questions, others: others)
        let button = questions > 0 ? answerButton(questions) : others.first.map(fixButton)
        return OverviewVersionContent(
            steps: OverviewVersionStep.steps(.preparing), title: title,
            sentence: questions == 0 && others.count == 1 ? writtenSentence(others[0]) ?? untilApproved : untilApproved,
            buttons: [button].compactMap(\.self),
            groups: [needsGroup, risksGroup, secondReviewGroup, aloneGroup, elsewhereGroup].compactMap(\.self)
        )
    }

    /// The one thing to do, or how many are left: "Answer 4 questions to
    /// submit 1.2.2".
    static func waitingTitle(version: String, questions: Int, others: [SubmissionBlocker]) -> String {
        let things = others.count + (questions > 0 ? 1 : 0)
        if things == 1, let only = others.first { return title(for: only, version: version) }
        guard others.isEmpty else {
            return String(localized: "\(things) things left before you submit \(version)", comment: "kind:title · version card")
        }
        return questions == 1
            ? String(localized: "Answer 1 question to submit \(version)", comment: "kind:title · version card")
            : String(localized: "Answer \(questions) questions to submit \(version)", comment: "kind:title · version card")
    }

    private func moreQuestionsTitle(_ count: Int) -> String {
        count == 1
            ? String(localized: "Answer 1 more question to submit \(version)", comment: "kind:title · version card")
            : String(localized: "Answer \(count) more questions to submit \(version)", comment: "kind:title · version card")
    }

    func answerButton(_ count: Int) -> OverviewVersionButton {
        let title = if !facts.answers.isEmpty {
            String(localized: "Continue…", comment: "kind:button · version card, back to Apple’s questions")
        } else if count == 1 {
            String(localized: "Answer 1 Question…", comment: "kind:button · version card")
        } else {
            String(localized: "Answer \(count) Questions…", comment: "kind:button · version card")
        }
        return OverviewVersionButton(id: "answer", title: title, action: .answerQuestions, isPrimary: true)
    }

    private var answersToSave: OverviewVersionContent {
        OverviewVersionContent(
            steps: OverviewVersionStep.steps(.preparing),
            title: String(localized: "Save your answers to submit \(version)", comment: "kind:title · version card, every question answered"),
            sentence: untilApproved,
            buttons: [checkAnswersButton], groups: [needsGroup, risksGroup, secondReviewGroup, aloneGroup].compactMap(\.self)
        )
    }

    var checkAnswersButton: OverviewVersionButton {
        OverviewVersionButton(
            id: "answer", title: String(localized: "Check Answers…", comment: "kind:button · version card, every question answered"),
            action: .answerQuestions, isPrimary: true
        )
    }

    private var needsBuild: OverviewVersionContent {
        OverviewVersionContent(
            steps: OverviewVersionStep.steps(.preparing),
            title: String(localized: "Upload a build to start \(version)", comment: "kind:title · version card, no build yet"),
            sentence: String(
                localized: "In Xcode: Product → Archive, then Distribute App. Atlas shows it here when it arrives.",
                comment: "kind:description · version card, no build yet"
            ),
            buttons: [OverviewVersionButton(
                id: "xcode", title: String(localized: "Open Xcode", comment: "kind:button · version card"), action: .openXcode, isPrimary: true
            )],
            groups: [needsGroup, secondReviewGroup, aloneGroup].compactMap(\.self)
        )
    }

    private var risky: OverviewVersionContent {
        let count = facts.risks.count
        return OverviewVersionContent(
            steps: OverviewVersionStep.steps(.preparing),
            title: count == 1
                ? String(localized: "Fix 1 thing before you submit \(version)", comment: "kind:title · version card, risks only")
                : String(localized: "Fix \(count) things before you submit \(version)", comment: "kind:title · version card, risks only"),
            sentence: String(
                localized: "You can submit now, but Apple may reject it.",
                comment: "kind:description · version card, risks only"
            ),
            buttons: [OverviewVersionButton(
                id: "submit", title: String(localized: "Submit Anyway…", comment: "kind:button · version card, risks only"), action: .submit(.version)
            )],
            groups: [risksGroup, secondReviewGroup, countriesGroup, elsewhereGroup].compactMap(\.self)
        )
    }

    private var ready: OverviewVersionContent {
        OverviewVersionContent(
            steps: OverviewVersionStep.steps(.ready),
            title: String(localized: "\(version) is ready to submit", comment: "kind:title · version card"),
            sentence: arrivedText ?? String(localized: "Apple reviews it first, then people get it.", comment: "kind:description · version card, ready"),
            buttons: [OverviewVersionButton(id: "submit", title: String(localized: "Submit for Review…"), action: .submit(.version), isPrimary: true)],
            groups: [secondReviewGroup, countriesGroup, elsewhereGroup].compactMap(\.self)
        )
    }

    /// "Build 45 arrived today at 14:20. It shows the free week to new
    /// people.", after Change the App….
    private var arrivedText: String? {
        guard let build = facts.arrivedBuild else { return nil }
        let arrived = build.uploaded.map { date in
            String(
                localized: "Build \(build.number) arrived \(AnalyticsText.moment(date, now: facts.now)).",
                comment: "kind:description · version card, the build with a fix; e.g. “Build 45 arrived today at 14:20.”"
            )
        } ?? String(localized: "Build \(build.number) arrived.", comment: "kind:description · version card, the build with a fix")
        return [arrived, build.summary].compactMap(\.self).joined(separator: " ")
    }

    /// What waiting means for people.
    private var untilApproved: String {
        guard let live = facts.liveVersion, live != version else {
            return String(localized: "People get it once Apple approves it.", comment: "kind:description · version card, before the first release")
        }
        return String(localized: "Until Apple approves it, people keep getting \(live).", comment: "kind:description · version card")
    }
}
