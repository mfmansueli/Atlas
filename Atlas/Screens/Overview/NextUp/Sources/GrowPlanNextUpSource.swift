//
//  GrowPlanNextUpSource.swift
//  Atlas
//

import Foundation

/// The Grow plan's accepted steps (boards 97 and 99): accepting a step
/// puts it in Next up at its own impact, nothing is sent. A step for the
/// app's code opens the Overview, where the plan card starts Change the
/// App…; the others open their section.
struct GrowPlanNextUpSource: NextUpSource {
    var steps: [GrowPlanStep]
    /// When the plan arrived: a step without a decision date sorts there.
    var planDate: Date

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        steps.filter { $0.decision == .accepted }.map { step in
            NextUpEntry(
                id: "growPlan.\(step.id)",
                impact: Self.impact(of: step.impact),
                date: step.decidedAt ?? planDate,
                tone: .ai,
                systemImage: "sparkles",
                title: step.title,
                why: step.why,
                pills: [NextUpEntry.Pill(text: String(localized: "In the plan", comment: "kind:pill · Next up, a Grow plan step"), style: .machineTranslated)],
                source: String(localized: "Grow plan", comment: "kind:label · Next up, where an item came from"),
                howSure: step.confidence,
                action: Self.action(for: step),
                menuDetail: String(localized: "From the Grow plan · \(step.expected)", comment: "kind:description · menu bar, Next up line")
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

    private static func action(for step: GrowPlanStep) -> NextUpAction {
        guard let section = step.area.section else {
            return NextUpAction(
                title: String(localized: "Show the Plan", comment: "kind:button · Next up, a Grow plan step for the app's code"),
                style: .secondary,
                effect: .open(.overview, nil)
            )
        }
        return NextUpAction(
            title: String(localized: "Open \(section.title)", comment: "kind:button · Next up, a Grow plan step's section"),
            style: .secondary,
            effect: .open(section, nil)
        )
    }
}
