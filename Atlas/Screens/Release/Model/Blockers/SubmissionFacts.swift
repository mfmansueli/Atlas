//
//  SubmissionFacts.swift
//  Atlas
//

import Foundation

/// What Atlas knows about a version before it goes to App Review, from
/// wherever it was read (the release model and the kept App Information
/// model in the window, App Store Connect for the MCP tools), so every
/// place works out the same `blockers`. What wasn't read is nil and stops
/// nothing: Atlas only says what it knows.
struct SubmissionFacts: Hashable, Sendable {
    /// The build that would go: the one chosen, else the attached one or
    /// the newest that's ready.
    var build: ReleaseBuild?
    /// A build is ready to choose, though none is chosen.
    var hasReadyBuild = false
    /// One row per language; empty for a first version.
    var whatsNew: [WhatsNewRow] = []
    /// The answer the build carries, chosen in the sheet or kept in Export
    /// Compliance.
    var encryption: EncryptionAnswer?
    var isReviewInformationComplete = true
    /// App Compliance's regulations to answer and answers to enter in App
    /// Store Connect; nil until the page could be worked out.
    var compliance: ComplianceCounts?
    /// Age Rating's questions without an answer, queued answers counting
    /// as given; nil until App Information was read.
    var unansweredAgeRating: [AgeRatingQuestion]?
    /// Whether the primary language has a screenshot in App Store Connect, on
    /// any device of an iPhone or iPad app and on the app's own otherwise;
    /// nil until Screenshots was read for this version.
    var screenshots: Screenshots?

    /// The primary language's screenshots, as Screenshots last read them.
    struct Screenshots: Hashable, Sendable {
        var primary: StoreLocale
        /// The device its page opens on: iPhone, or the app's own when it's
        /// made only for Mac, Apple Vision Pro or Apple Watch.
        var displayType: ScreenshotDisplayType
        var hasAny: Bool
    }

    /// App Compliance, counted as its page counts it.
    struct ComplianceCounts: Hashable, Sendable {
        var toAnswer: Int
        var toEnter: Int
        /// The ones to answer that the version card asks.
        var asked: Int

        init(toAnswer: Int, toEnter: Int, asked: Int = 0) {
            self.toAnswer = toAnswer
            self.toEnter = toEnter
            self.asked = asked
        }

        init(_ report: ComplianceReport) {
            self.init(
                toAnswer: report.needCount, toEnter: report.toEnterCount,
                asked: OverviewQuestionBuilder.complianceRules.count { OverviewQuestionBuilder.isAsked($0, in: report) }
            )
        }
    }

    /// What stops the version, in the order the Submit sheet names them.
    var blockers: [SubmissionBlocker] {
        var blockers: [SubmissionBlocker] = []
        if build == nil { blockers.append(.build(isOneReady: hasReadyBuild)) }
        let missing = whatsNew.filter(\.isMissing).map(\.locale)
        if !missing.isEmpty { blockers.append(.whatsNew(missing: missing)) }
        if encryption == nil { blockers.append(.encryption) }
        if !isReviewInformationComplete { blockers.append(.reviewInformation) }
        if let compliance, compliance.toAnswer + compliance.toEnter > 0 {
            blockers.append(.appCompliance(toAnswer: compliance.toAnswer, toEnter: compliance.toEnter, asked: compliance.asked))
        }
        if let unanswered = unansweredAgeRating, !unanswered.isEmpty { blockers.append(.ageRating(unanswered: unanswered)) }
        if let screenshots, !screenshots.hasAny { blockers.append(.screenshots(primary: screenshots.primary, displayType: screenshots.displayType)) }
        return blockers
    }
}
