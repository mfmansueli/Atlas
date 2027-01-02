//
//  SourceTableRow.swift
//  Atlas
//

import SwiftUI

/// One row of By source (board 95): the name (and what it is), the
/// counts, the downloads with their split, and the rate cell in Headline,
/// with Too few or the change against the period before beside it.
struct SourceTableRow: View {
    let row: TwoPathSourceRow
    let isCompact: Bool

    var body: some View {
        GridRow {
            VStack(alignment: .leading, spacing: 0) {
                Text(row.name)
                    .atlasTextStyle(.callout)
                    .fontWeight(.semibold)
                if let detail = row.source?.detail {
                    Text(detail).atlasTextStyle(.subheadline).foregroundStyle(Palette.label2)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(minWidth: Metrics.analyticsNameMinWidth, alignment: .leading)
            if !isCompact {
                count(row.hasImpressions ? AnalyticsText.count(row.impressions) : "—")
                count(AnalyticsText.count(row.pageViews))
            }
            VStack(alignment: .trailing, spacing: 0) {
                count(AnalyticsText.count(row.downloads))
                if let detail = row.downloadsDetail {
                    Text(detail).atlasTextStyle(.subheadline).monospacedDigit().foregroundStyle(Palette.label2).lineLimit(1)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Spacing.xSmall) {
                    Text(row.cell.text)
                        .atlasTextStyle(row.cell.isQuiet ? .callout : .headline)
                        .monospacedDigit()
                        .foregroundStyle(row.cell.isQuiet ? Palette.label2 : Palette.label)
                        .lineLimit(1)
                    if row.cell.isTooFew {
                        Pill(text: Verdict.tooFew.word)
                    } else if let verdict = row.verdict {
                        VerdictPill(verdict: verdict, howSure: row.verdictSureness)
                    }
                }
                if let hint = row.cell.hint {
                    Text(hint)
                        .atlasTextStyle(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(row.spoken))
        .accessibilityIdentifier("analytics.sources.row.\(row.id)")
    }

    private func count(_ text: String) -> some View {
        Text(text)
            .atlasTextStyle(.callout)
            .monospacedDigit()
            .foregroundStyle(text == "—" ? Palette.label3 : Palette.label)
            .lineLimit(1)
    }
}
