//
//  OverviewTestSupport.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Shared fixtures for the Overview's tests (board 105): Alba 1.2.2 before
/// submitting, in the board's own numbers.
enum OverviewTestSupport {
    static let appID = "6450100001"
    static let appName = "Alba"
    static let version = "1.2.2"
    /// Nov 29, 2026, 14:32 UTC.
    static let now = Date(timeIntervalSince1970: 1_795_962_720)

    static func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: now) ?? now
    }

    // MARK: - Apple's questions

    static let newQuestions: [AgeRatingQuestion] = [.socialMedia, .sharedLocation, .datingAndRelationships]

    /// Age Rating's three new questions, then the EU's.
    static var questions: [OverviewQuestion] {
        let builder = OverviewQuestionBuilder(appName: appName)
        return newQuestions.map(builder.question) + [builder.question(.traderStatus)]
    }

    static var questionBlockers: [SubmissionBlocker] {
        [.ageRating(unanswered: newQuestions), .appCompliance(toAnswer: 1, toEnter: 0)]
    }

    // MARK: - Risks

    static func risk(
        _ check: ReviewRiskCheckID, _ subject: String, level: ReviewRiskLevel = .likely, locales: [String] = [], excerpt: String = "",
        howSure: HowSure = .sure, arguments: [String: String] = [:], foundBy: String? = nil
    ) -> ReviewRisk {
        ReviewRisk(
            check: check, subject: subject, level: level, title: "A risk", why: "Why it matters.",
            evidence: locales.map { ReviewRiskEvidence(place: "Place · \($0)", excerpt: excerpt, locale: $0) }, howSure: howSure,
            fix: ReviewRiskFix(advice: "What to do.", arguments: arguments), foundBy: foundBy
        )
    }

    /// 1.2.1 in What's New of these languages.
    static func whatsNewRisk(_ locales: [String] = ["de-DE", "fr-FR", "it"]) -> ReviewRisk {
        risk(.whatsNew, "whatsNew.otherVersion", locales: locales, excerpt: "New in 1.2.1: calmer mornings")
    }

    static func privacyLinkRisk(howSure: HowSure = .notVerySure) -> ReviewRisk {
        risk(
            .links, "broken.https://alba.example/privacy", locales: ["en-US", "de-DE"], howSure: howSure, arguments: ["field": ListingField.privacyPolicyURL.rawValue]
        )
    }

    // MARK: - The version card

    static func facts(_ phase: ReleasePhase = .prepare) -> OverviewVersionFacts {
        OverviewVersionFacts(appName: appName, version: version, liveVersion: "1.2.1", nextVersion: "1.2.3", phase: phase, now: now)
    }

    static func content(_ phase: ReleasePhase = .prepare, _ change: (inout OverviewVersionFacts) -> Void = { _ in }) -> OverviewVersionContent {
        var facts = facts(phase)
        change(&facts)
        return OverviewVersionBuilder(facts: facts).content()
    }

    // MARK: - The lower list

    static func entry(_ id: String, _ impact: NextUpImpact, daysAgo days: Int = 0, title: String? = nil, isMade: Bool = false) -> NextUpEntry {
        NextUpEntry(
            impact: impact, date: daysAgo(days),
            row: OverviewRowContent(id: id, tone: .neutral, lead: .symbol("circle"), title: title ?? id, action: .effect(.reviewPush)),
            menuDetail: "Open", isMade: isMade
        )
    }

    static func step(
        _ order: Int, _ title: String, area: GrowPlanArea = .storePage, impact: GrowPlanImpact = .reach, decision: GrowPlanDecision = .suggested
    ) -> GrowPlanStep {
        GrowPlanStep(id: "s\(order)", order: order, title: title, why: "Why \(order)", expected: "more", impact: impact, area: area, decision: decision)
    }

    static func plan(_ steps: [GrowPlanStep]) -> GrowPlan {
        GrowPlan(id: "plan", appID: appID, client: "Claude Code", createdAt: now, checkOn: now.addingTimeInterval(21 * 86400), steps: steps)
    }
}
