//
//  PushProgressSteps.swift
//  Atlas
//

import SwiftUI

/// Under an open push row: each step of the change with its state, and how
/// many countries or languages it reached. A change with one step shows
/// its countries straight away.
struct PushProgressSteps: View {
    /// The row's ID, for its steps' own.
    let rowID: String
    let steps: [PushProgressStep]
    @Binding var disclosures: PushProgressDisclosures

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            if steps.count == 1, let parts = steps[0].parts {
                PushProgressParts(parts: parts)
            } else {
                ForEach(steps) { step in
                    row(step)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func row(_ step: PushProgressStep) -> some View {
        let id = PushProgressDisclosures.stepID(step.id, of: rowID)
        // A step with a refusal opens by itself: that's what needs a look.
        let startsOpen = (step.parts?.refusedCount ?? 0) > 0
        let isOpen = step.parts != nil && disclosures.isOpen(id, startsOpen: startsOpen)
        PushProgressStepRow(step: step, identifier: "push.step.\(id)", disclosure: step.parts == nil ? nil : PushRowDisclosure(
            isOpen: isOpen, title: step.title, identifier: "push.step.\(id).toggle",
            toggle: { disclosures.toggle(id, startsOpen: startsOpen) }
        ))
        if isOpen, let parts = step.parts {
            PushProgressParts(parts: parts)
                .padding(.leading, Metrics.pushStateWidth + Spacing.small)
                .padding(.bottom, Spacing.xxSmall)
        }
    }
}

#Preview {
    @Previewable @State var disclosures = PushProgressDisclosures()
    PushProgressSteps(rowID: "change.a", steps: [
        PushProgressStep(id: 0, title: "Subscription", state: .done, fraction: 1),
        PushProgressStep(id: 1, title: "Texts", state: .sending, fraction: 0),
        PushProgressStep(id: 2, title: "Prices", state: .waiting, fraction: 0),
    ], disclosures: $disclosures)
        .padding()
        .frame(width: 520)
}
