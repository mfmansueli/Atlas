//
//  OverviewVersionFacts.swift
//  Atlas
//

import Foundation

/// Everything the version card reads, gathered once so its words can be
/// checked without the app around them.
struct OverviewVersionFacts: Hashable, Sendable {
    /// A build that arrived from a branch Atlas followed.
    struct ArrivedBuild: Hashable, Sendable {
        var number: String
        var uploaded: Date?
        /// What it changes, one sentence from the assistant.
        var summary: String?
    }

    var appName: String
    /// The version this is about: "1.2.2".
    var version: String
    /// The version people get now; nil before the first release.
    var liveVersion: String?
    var phase: ReleasePhase
    var now: Date = .now

    // MARK: Before submitting

    var blockers: [SubmissionBlocker] = []
    /// The questions answered here, one at a time.
    var questions: [OverviewQuestion] = []
    var answers: OverviewQuestionDraftStore.Answers = [:]
    /// What the last check found that Apple may reject the version for.
    var risks: [ReviewRisk] = []
    var risksCheckedAt: Date?
    /// Risks fixed here since, waiting for the next check.
    var fixed: [OverviewRowContent] = []
    /// The primary language, and whether its What’s New already names this
    /// version.
    var primaryLocale: String?
    var primaryNamesVersion = false
    var arrivedBuild: ArrivedBuild?

    // MARK: After submitting

    var sentAt: Date?
    var canCancel = true
    var isCanceling = false
    /// The day Apple releases an approved version by itself.
    var releaseDate: Date?
    var rejection: RejectionReport?
    /// The assistant is reading Apple’s message now.
    var isReadingRejection = false
    /// Who reads it, and would suggest fixes.
    var client = MCPClientKind.claudeCode.title

    /// Questions without an answer yet.
    var openQuestions: [OverviewQuestion] {
        questions.filter { answers[$0.id] == nil }
    }
}
