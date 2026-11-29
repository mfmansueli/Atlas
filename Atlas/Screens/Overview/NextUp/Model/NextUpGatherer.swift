//
//  NextUpGatherer.swift
//  Atlas
//

import Foundation

/// Reads Next up's sources from Atlas's stores (board 97), for the
/// Overview and the menu bar alike, and ranks them.
///
/// Hook for more sources: `NextUpGatherer.extraSources` — each closure
/// returns the sources it has for an app (another agent adds "accepted
/// Grow plan steps" there), and they're ranked with the rest.
@MainActor
struct NextUpGatherer {
    var changes: ChangeQueue
    var suggestions: FieldSuggestionStore
    var analytics: AnalyticsStore?
    var reviews: ReviewsStore?
    var risks: ReviewRiskCenter = .shared
    /// The assistant's Grow plans: accepted steps join Next up (board 99).
    var plans: GrowPlanStore = .shared
    /// On Free, suggested review replies don't exist.
    var isFree = false

    /// More sources per app, ranked with the built-in ones.
    static var extraSources: [@MainActor (StoreApp.ID) -> [any NextUpSource]] = []

    /// What the version waits on: "1.2.2" and its blockers.
    struct Blocked {
        var versionString: String
        var blockers: [SubmissionBlocker]
    }

    /// Every source for `appID`. `sectionCounts` are the sidebar's counts
    /// (prices, captions, events…), nil where the caller has none.
    func sources(for appID: StoreApp.ID, blocked: Blocked?, sectionCounts: [AppWorkspaceSection: Int] = [:]) -> [any NextUpSource] {
        var sources: [any NextUpSource] = []
        if let blocked { sources.append(BlockerNextUpSource(versionString: blocked.versionString, blockers: blocked.blockers)) }
        if let report = risks.lastReport(for: appID) { sources.append(ReviewRiskNextUpSource(report: report)) }
        sources.append(WaitingChangesNextUpSource(changes: changes.changes(for: appID)))
        sources.append(SuggestionsNextUpSource(suggestions: suggestions.toReview(for: appID)))
        if !sectionCounts.isEmpty { sources.append(SectionCountsNextUpSource(counts: sectionCounts, date: .distantPast)) }
        if let analytics, analytics.setup(for: appID) == .ready {
            sources.append(FindingsNextUpSource(findings: analytics.findings(for: appID).open))
        }
        if let reviews, !isFree { sources.append(ReviewRepliesNextUpSource(count: reviews.suggestionCount(for: appID), date: .distantPast)) }
        if let plan = plans.plan(for: appID), !plan.isDismissed {
            sources.append(GrowPlanNextUpSource(steps: plan.steps, planDate: plan.createdAt))
        }
        for extra in Self.extraSources {
            sources += extra(appID)
        }
        return sources
    }

    func snapshot(
        for app: StoreApp, primaryLocale: String?, blocked: Blocked?, sectionCounts: [AppWorkspaceSection: Int] = [:], now: Date = .now
    ) -> NextUpSnapshot {
        let context = NextUpContext(appID: app.id, appName: app.name, primaryLocale: primaryLocale, now: now)
        return NextUpBuilder.build(sources(for: app.id, blocked: blocked, sectionCounts: sectionCounts), context: context)
    }

    /// The sidebar counts Next up names on its own: the sections whose
    /// suggestions aren't field suggestions.
    static func sectionCounts(_ counts: SectionBadgeCounts) -> [AppWorkspaceSection: Int] {
        Dictionary(uniqueKeysWithValues: SectionCountsNextUpSource.sections.map { ($0, counts.count(for: $0)) }).filter { $0.value > 0 }
    }
}
