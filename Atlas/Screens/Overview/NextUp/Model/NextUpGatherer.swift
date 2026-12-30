//
//  NextUpGatherer.swift
//  Atlas
//

import Foundation

/// Reads the app's stores and lists what's worth doing: the Overview's
/// lower list, and every app's lines in the menu bar.
@MainActor
struct NextUpGatherer {
    var changes: ChangeQueue
    var suggestions: FieldSuggestionStore
    var analytics: AnalyticsStore?
    var reviews: ReviewsStore?
    var risks: ReviewRiskCenter = .shared
    var plans: GrowPlanStore = .shared
    var appChanges: ChangeAppStore = .shared
    /// On Free, suggested review replies don't exist.
    var isFree = false
    /// Where Apple keeps an app off sale (`OffSaleReader`).
    var offSale: @MainActor (StoreApp.ID) -> [OffSaleNotice] = { _ in [] }

    /// What the version waits on: "1.2.2" and its blockers.
    struct Blocked {
        var versionString: String
        var blockers: [SubmissionBlocker]

        var asksAgeRating: Bool {
            blockers.contains { if case .ageRating = $0 { true } else { false } }
        }
    }

    /// Every source for the menu bar. The Overview says in its version card
    /// what's in Apple's way, so it asks for `whenYouHaveTime`.
    /// `deadline` is the age rating answers Apple wants by a day.
    func sources(for appID: StoreApp.ID, blocked: Blocked?, deadline: AgeRatingDeadline? = nil) -> [any NextUpSource] {
        var sources: [any NextUpSource] = []
        let isBlocking = blocked?.asksAgeRating == true
        if let blocked {
            sources.append(BlockerNextUpSource(
                versionString: blocked.versionString, blockers: blocked.blockers, deadline: isBlocking ? deadline : nil
            ))
        }
        if let deadline, !isBlocking { sources.append(AgeRatingDeadlineNextUpSource(deadline: deadline)) }
        sources += everywhere(for: appID, asksAgeRatingAbove: isBlocking || deadline != nil)
        if let plan = plans.plan(for: appID), !plan.isDismissed {
            sources.append(GrowPlanNextUpSource(steps: plan.steps, planDate: plan.createdAt))
        }
        return sources
    }

    /// The Overview's: with the sidebar's counts (prices, captions,
    /// events…) and the changes that did worse. Changes made for a plan's
    /// step show on that step.
    func whenYouHaveTime(for appID: StoreApp.ID, sectionCounts: [AppWorkspaceSection: Int], results: [ResultEntry]) -> [any NextUpSource] {
        var sources = everywhere(for: appID)
        if !sectionCounts.isEmpty { sources.append(SectionCountsNextUpSource(counts: sectionCounts, date: .distantPast)) }
        sources.append(ResultsNextUpSource(results: results))
        return sources
    }

    private func everywhere(for appID: StoreApp.ID, asksAgeRatingAbove: Bool = false) -> [any NextUpSource] {
        var sources: [any NextUpSource] = []
        if let report = risks.lastReport(for: appID) {
            sources.append(ReviewRiskNextUpSource(report: report, hidesUnansweredAgeRating: asksAgeRatingAbove))
        }
        sources.append(OffSaleNextUpSource(notices: offSale(appID), hidesMissingRating: asksAgeRatingAbove))
        sources.append(WaitingChangesNextUpSource(changes: changes.counted(changes.changes(for: appID))))
        sources.append(SuggestionsNextUpSource(suggestions: suggestions.toReview(for: appID)))
        let links = appChanges.links(appID: appID).filter { $0.phase == .changed || $0.phase == .waitingForBuild }
        let steps = Set(plans.plan(for: appID).flatMap { $0.isDismissed ? nil : $0.steps.map(\.id) } ?? [])
        sources.append(ChangeAppNextUpSource(links: links.filter { link in link.request.planStepID.map { !steps.contains($0) } ?? true }))
        if let analytics, analytics.setup(for: appID) == .ready {
            sources.append(FindingsNextUpSource(findings: analytics.findings(for: appID).open, changing: Set(links.compactMap(\.request.findingID))))
        }
        if let reviews, !isFree { sources.append(ReviewRepliesNextUpSource(count: reviews.suggestionCount(for: appID), date: .distantPast)) }
        return sources
    }

    func snapshot(
        for app: StoreApp, primaryLocale: String?, blocked: Blocked?, deadline: AgeRatingDeadline? = nil, now: Date = .now
    ) -> NextUpSnapshot {
        let context = NextUpContext(appID: app.id, appName: app.name, primaryLocale: primaryLocale, now: now, version: blocked?.versionString)
        return NextUpBuilder.build(sources(for: app.id, blocked: blocked, deadline: deadline), context: context)
    }

    /// The sidebar counts the list names on its own: the sections whose
    /// suggestions aren't field suggestions.
    static func sectionCounts(_ counts: SectionBadgeCounts) -> [AppWorkspaceSection: Int] {
        Dictionary(uniqueKeysWithValues: SectionCountsNextUpSource.sections.map { ($0, counts.count(for: $0)) }).filter { $0.value > 0 }
    }
}
