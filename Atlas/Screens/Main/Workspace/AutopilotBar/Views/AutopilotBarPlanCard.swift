//
//  AutopilotBarPlanCard.swift
//  Atlas
//

import SwiftUI

/// The grow plan, compact, in the open Autopilot bar (board 99 · Plan of 3,
/// inside board 80's panel): the “Plan of 3” pill, who wrote it and how
/// sure, “Plan to grow Alba”, the first three steps with their reason, then Show
/// on Overview · Dismiss · Accept Plan. Shown while the plan's steps wait
/// for the person; once they decide, Overview has it.
struct AutopilotBarPlanCard: View {
    let plan: GrowPlan
    let appName: String
    let onShow: () -> Void
    let onDismiss: () -> Void
    let onAccept: () -> Void

    /// The steps the card lists.
    static let shownSteps = 3

    var body: some View {
        let shown = Array(plan.steps.prefix(Self.shownSteps))
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(spacing: Spacing.xSmall) {
                Pill(
                    text: String(localized: "Plan of \(shown.count)", comment: "kind:pill · the Autopilot bar's grow plan"), style: .machineTranslated
                )
                Text(source)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
            Text(String(localized: "Plan to grow \(appName)", comment: "kind:section-title · the grow plan, on the Overview and above the Autopilot bar"))
                .atlasTextStyle(.headline)
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                ForEach(shown) { step in
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                        Text(verbatim: "\(step.order)")
                            .atlasTextStyle(.callout)
                            .fontWeight(.bold)
                            .monospacedDigit()
                        Text("\(Text(verbatim: step.title)) \(Text(verbatim: "· \(step.why)").foregroundStyle(Palette.label2))")
                            .atlasTextStyle(.callout)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            HStack(spacing: Spacing.small) {
                Button(String(localized: "Show on Overview", comment: "kind:button · Plain"), action: onShow)
                    .plainButton()
                    .accessibilityIdentifier("barPlan.show")
                Spacer()
                Button(String(localized: "Dismiss", comment: "kind:button · the Autopilot bar's grow plan"), action: onDismiss)
                    .secondaryButton()
                    .accessibilityIdentifier("barPlan.dismiss")
                Button(String(localized: "Accept Plan", comment: "kind:button · Primary"), action: onAccept)
                    .primaryButton()
                    .accessibilityIdentifier("barPlan.accept")
            }
        }
        .padding(Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .suggestionSurface(isSettling: false, arrivalKey: plan.id, arrivedAt: plan.createdAt, cornerRadius: Radius.card)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(plan.accessibilityLabel))
        .accessibilityIdentifier("barPlan.card")
    }

    /// “Claude Code · Fairly sure”: the least sure of the steps shown.
    private var source: String {
        let sure = plan.steps.prefix(Self.shownSteps).compactMap(\.confidence).min { $0.rawValue < $1.rawValue }
        return [plan.client, sure?.word].compactMap(\.self).joined(separator: " · ")
    }
}
