//
//  TrialsCard.swift
//  Atlas
//

import SwiftUI

/// The top of Pricing → Results (board 101): "Trials: fewer than 1 in 10
/// start one", why with its one number, three MetricTiles (README-DS
/// §18.7) side by side as long as each keeps 170 pt, and how long until
/// it's Fairly sure at today's traffic.
struct TrialsCard: View {
    let summary: TrialsSummary

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(summary.title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("pricing.offerResults.trials.title")
                Text(summary.why)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            AdaptiveGridLayout(minimumWidth: Metrics.metricTileMinWidth, spacing: Spacing.small) {
                ForEach(summary.tiles) { tile in
                    MetricTile(
                        label: tile.label, value: tile.value, hint: tile.hint, verdict: tile.verdict, howSure: tile.howSure,
                        valueIsWords: tile.valueIsWords
                    )
                    .accessibilityIdentifier("pricing.offerResults.tile.\(tile.id)")
                }
            }
            .padding(.top, Spacing.xxSmall)
            if let timeToAnswer = summary.timeToAnswer {
                Text(timeToAnswer.text)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("pricing.offerResults.timeToAnswer")
            }
        }
        .accessibilityIdentifier("pricing.offerResults.trials")
    }
}
