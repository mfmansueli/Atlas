//
//  GrowPlanNextUpSource.swift
//  Atlas
//

import Foundation

/// The grow plan's accepted steps, for the menu bar. On the Overview the
/// plan is the order of the list itself (`OverviewPlanRows`).
struct GrowPlanNextUpSource: NextUpSource {
    var steps: [GrowPlanStep]
    /// When the plan arrived: a step without a decision date sorts there.
    var planDate: Date

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        steps.filter { $0.decision == .accepted }.map { step in
            NextUpEntry(
                impact: Self.impact(of: step.impact),
                date: step.decidedAt ?? planDate,
                row: OverviewRowContent(
                    id: "growPlan.\(step.id)", tone: .ai, lead: .symbol("sparkles"), title: step.title, line: step.why,
                    action: .effect(.open(step.area.section ?? .overview, nil))
                ),
                menuDetail: String(localized: "From your plan", comment: "kind:description · menu bar, a step of the grow plan")
            )
        }
    }

    static func impact(of impact: GrowPlanImpact) -> NextUpImpact {
        switch impact {
        case .blocksReview: .blocksAppReview
        case .revenue: .revenue
        case .reach: .reach
        case .polish: .polish
        }
    }
}
