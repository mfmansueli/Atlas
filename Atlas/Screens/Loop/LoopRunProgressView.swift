//
//  LoopRunProgressView.swift
//  Atlas
//

import SwiftUI

/// An assistant's run counted in its units (README-DS §7 v2 Working,
/// boards 99 and 100): the spark, still, and the current unit's headline
/// sweeping (the one loop on screen) with “2 of 4” beside it; the bar,
/// moving one unit at a time and never sweeping itself; then each unit:
/// done (ok check), now (the ai spark), later (label3). Under Reduce Motion
/// the headline doesn't sweep and the bar jumps; the count says the same.
struct LoopRunProgressView: View {
    let headline: String
    /// The current unit counts as reached: “2 of 4” fills half the bar.
    let progress: AIProgress
    let units: [LoopRunUnit]
    var isWorking = true

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(spacing: Spacing.xSmall) {
                Image(systemName: "sparkle")
                    .foregroundStyle(Palette.ai)
                    .accessibilityHidden(true)
                Text(headline)
                    .atlasTextStyle(.headline)
                    .aiSweep(isWorking)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(progress.label)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .monospacedDigit()
            }
            AIProgressBar(value: progress.fraction, isWorking: false)
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                ForEach(units) { unit in
                    row(unit)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("loop.runProgress")
    }

    private func row(_ unit: LoopRunUnit) -> some View {
        Label {
            Text(unit.title)
                .foregroundStyle(unit.state == .later ? Palette.label3 : Palette.label)
        } icon: {
            switch unit.state {
            case .done: Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.ok)
            case .now: Image(systemName: "sparkle").foregroundStyle(Palette.ai)
            case .later: Image(systemName: "circle").foregroundStyle(Palette.label3)
            case .failed: Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Palette.warn)
            }
        }
        .atlasTextStyle(.callout)
    }
}

#Preview {
    LoopRunProgressView(
        headline: "Reading Analytics", progress: AIProgress(done: 2, total: 4),
        units: GrowPlanRunProgress(current: .analytics).units
    )
    .padding()
    .frame(width: 480)
}
