//
//  OverviewLaterBuilder.swift
//  Atlas
//

import Foundation

/// Puts the lower list together: revenue, then what brings more people,
/// then the rest; or the plan's steps first, numbered.
enum OverviewLaterBuilder {
    /// `shownAbove`: ids the version card already shows. What Apple may
    /// stop on is only ever its card's: after submitting, it waits for the
    /// next version.
    static func content(
        appName: String, entries: [NextUpEntry], plan: GrowPlan?, follows: [GrowPlanStep.ID: GrowPlanStepFollow] = [:],
        shownAbove: Set<OverviewRowContent.ID> = [], isPutOff: (OverviewRowContent.ID) -> Bool = { _ in false }
    ) -> OverviewLaterContent {
        let rows = entries.filter { $0.impact != .blocksAppReview }.map(\.row).filter { !shownAbove.contains($0.id) && !isPutOff($0.id) }
        let planRows = plan.map { OverviewPlanRows(plan: $0, follows: follows).rows } ?? []
        guard let plan, !plan.isDismissed, !planRows.isEmpty else {
            return OverviewLaterContent(
                title: String(localized: "When you have time", comment: "kind:section-title · the Overview’s lower list"),
                subtitle: String(
                    localized: "These can help \(appName) grow. Apple doesn’t need them.", comment: "kind:description · the Overview’s lower list"
                ),
                rows: rows
            )
        }
        // The plan orders the list; what it left out comes after its steps.
        let titles = Set(planRows.map(\.title))
        return OverviewLaterContent(
            title: String(localized: "Plan to grow \(appName)", comment: "kind:section-title · the grow plan, on the Overview and above the Autopilot bar"),
            subtitle: OverviewPlanRows(plan: plan, follows: follows).subtitle,
            rows: planRows + rows.filter { !titles.contains($0.title) }, shownCount: max(planRows.count, OverviewLaterContent.usualCount)
        )
    }
}
