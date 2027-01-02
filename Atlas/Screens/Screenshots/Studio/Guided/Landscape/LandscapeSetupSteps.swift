//
//  LandscapeSetupSteps.swift
//  Atlas
//

import SwiftUI

/// What to Make · Captures · Look, the current one in blue. All three stay
/// even when a step has one option: that's where the number and the
/// languages change.
struct LandscapeSetupSteps: View {
    let current: LandscapeSetupStep

    var body: some View {
        HStack(spacing: Metrics.setupStepGap) {
            ForEach(LandscapeSetupStep.allCases, id: \.self) { step in
                let isCurrent = step == current
                HStack(spacing: Spacing.xSmall) {
                    Text(step.number.formatted())
                        .atlasTextStyle(.footnote)
                        .foregroundStyle(isCurrent ? Color.white : Palette.label2)
                        .frame(width: Metrics.setupStepSize, height: Metrics.setupStepSize)
                        .background(isCurrent ? Palette.accent : Palette.fill2, in: Circle())
                    Text(step.title)
                        .atlasTextStyle(.headline)
                        .foregroundStyle(isCurrent ? Palette.label : Palette.label2)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(step.accessibilityLabel(current: current)))
                .accessibilityIdentifier("autopilot.landscape.step.\(step)")
            }
        }
        .accessibilityElement(children: .contain)
    }
}
