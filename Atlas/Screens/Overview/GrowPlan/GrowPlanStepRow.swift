//
//  GrowPlanStepRow.swift
//  Atlas
//

import SwiftUI

/// One step of the grow plan card (board 99), a `PlanStep`: the number on
/// its lead, the title with how sure and its state's pill, the why, the
/// gloss, “Expected: … · check on 20 Dec” and what it waits on, then the
/// action of the right kind: Answer… for what blocks App Review, Change
/// the App… (AI) for the app's code, else Dismiss and Accept; Undo once
/// decided.
struct GrowPlanStepRow: View {
    let step: GrowPlanStep
    let checkOn: Date
    var follow: GrowPlanStepFollow?
    let onAction: (GrowPlanStepAction) -> Void

    var body: some View {
        PlanStep(
            number: step.order, title: step.title, why: step.decision == .dismissed ? nil : step.why,
            expected: showsExpected ? step.expectedLine(checkOn: checkOn) : nil, state: step.decision.stepState
        ) {
            actions
        }
        .details(
            confidence: step.confidence, pill: pill, gloss: step.decision == .dismissed ? nil : step.gloss,
            note: follow?.note ?? suggestedNote, noteSystemImage: follow?.noteSystemImage ?? "eye"
        )
        .accessibilityIdentifier("growPlan.step.\(step.order)")
    }

    private var showsExpected: Bool {
        step.decision == .suggested || (step.decision == .accepted && follow == nil)
    }

    /// The assistant's note, while the step is only suggested.
    private var suggestedNote: String? {
        step.decision == .suggested ? step.note : nil
    }

    private var pill: Pill? {
        switch step.decision {
        case .suggested: nil
        case .accepted:
            follow.map { Pill(text: $0.pillText, style: $0 == .notPushed || isInXcode ? .accent : .ok) }
        case .dismissed: Pill(text: String(localized: "Dismissed", comment: "kind:pill · a grow plan step"), style: .neutral)
        case .done: Pill(text: String(localized: "Done", comment: "kind:pill · a grow plan step"), style: .ok)
        }
    }

    private var isInXcode: Bool {
        if case .inXcode = follow { return true }
        return false
    }

    @ViewBuilder
    private var actions: some View {
        switch step.decision {
        case .suggested:
            if step.impact == .blocksReview {
                Button(String(localized: "Answer…", comment: "kind:button · a grow plan step that blocks App Review")) { onAction(.answer) }
                    .rowActionButton()
                    .accessibilityIdentifier("growPlan.answer.\(step.order)")
            } else if step.area == .app {
                Button { onAction(.changeApp) } label: {
                    AIStartLabel(String(localized: "Change the App…", comment: "kind:button · AI, secondary"))
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("growPlan.changeApp.\(step.order)")
            } else {
                Button(String(localized: "Dismiss", comment: "kind:button · a grow plan step")) { onAction(.dismiss) }
                    .secondaryButton()
                    .accessibilityIdentifier("growPlan.dismiss.\(step.order)")
                Button(String(localized: "Accept", comment: "kind:button · a grow plan step")) { onAction(.accept) }
                    .rowActionButton()
                    .accessibilityIdentifier("growPlan.accept.\(step.order)")
            }
        case .accepted:
            if follow?.isChange == true {
                Button(String(localized: "Open", comment: "kind:button · a grow plan step's change to the app")) { onAction(.showChange) }
                    .secondaryButton()
                    .accessibilityIdentifier("growPlan.open.\(step.order)")
            } else {
                undo
            }
        case .dismissed:
            undo
        case .done:
            EmptyView()
        }
    }

    private var undo: some View {
        Button(String(localized: "Undo", comment: "kind:button · a grow plan step")) { onAction(.undo) }
            .plainButton()
            .accessibilityIdentifier("growPlan.undo.\(step.order)")
    }
}
