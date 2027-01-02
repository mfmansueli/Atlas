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
    /// The version after this one, once this one is out: "1.5".
    var nextVersion: String?
    var phase: ReleasePhase
    var now: Date = .now
    /// The version is only in Atlas: App Store Connect gets it with a push.
    var isOnlyHere = false
    /// Changes waiting in Review & Push.
    var waitingChanges = 0

    // MARK: Before submitting

    var blockers: [SubmissionBlocker] = []
    /// The newest build sent while none is ready: Apple is still processing
    /// it, or refused it.
    var unfinishedBuild: BuildUpload?
    /// The questions answered here, one at a time.
    var questions: [OverviewQuestion] = []
    var answers: OverviewQuestionDraftStore.Answers = [:]
    /// The age rating answers Apple wants from every app by a day, also
    /// with nothing being prepared.
    var ageRatingDeadline: AgeRatingDeadline?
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
    /// Who already wrote What’s New for every language without it.
    var whatsNewWriter: String?
    /// What else is ready, and what Apple has; nil until it’s read.
    var submit: SubmitFacts?

    // MARK: After submitting

    var sentAt: Date?
    /// What the version went with.
    var submission: VersionSubmission?
    var canCancel = true
    var isCanceling = false
    /// The day Apple releases an approved version by itself.
    var releaseDate: Date?
    var rejection: RejectionReport?
    /// The assistant is reading Apple’s message now.
    var isReadingRejection = false
    /// Who reads it, and would suggest fixes.
    var client = MCPServerController.defaultClientTitle

    /// Questions without an answer yet.
    var openQuestions: [OverviewQuestion] {
        questions.filter { answers[$0.id] == nil }
    }
}
