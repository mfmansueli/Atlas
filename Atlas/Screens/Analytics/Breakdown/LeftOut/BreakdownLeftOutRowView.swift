//
//  BreakdownLeftOutRowView.swift
//  Atlas
//

import SwiftUI

/// A territory the person left out (board 96), kept in Break It Down so
/// they can see what it was: greyed (label2), its name struck through in
/// label3, the neutral pill "Left out" and a Plain "Include Again". Its
/// numbers are in no total.
struct BreakdownLeftOutRowView: View {
    let row: BreakdownRow
    let layout: BreakdownColumnLayout
    let onInclude: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            HStack(spacing: Spacing.small) {
                if let region = row.regionCode {
                    FlagTile(regionCode: region).opacity(Metrics.loopDimmedOpacity)
                }
                // In a narrow column the pill and the button go under the
                // name, which wraps instead of being cut.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.small) {
                        name.fixedSize()
                        controls
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        name.fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: Spacing.small) { controls }
                    }
                }
            }
            .frame(minWidth: BreakdownColumnLayout.nameMinimum, maxWidth: .infinity, alignment: .leading)
            ForEach(layout.columns) { column in
                Text(text(column))
                    .atlasTextStyle(.callout)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                    .lineLimit(1)
                    .frame(width: layout.width(of: column), alignment: .trailing)
            }
        }
        .padding(.horizontal, Spacing.medium)
        .frame(minHeight: Metrics.tableHeaderHeight)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(String(localized: "\(row.name), left out", comment: "kind:accessibility-label · Analytics Break It Down")))
        .accessibilityIdentifier("analytics.breakdown.leftOut.\(row.id)")
    }

    private var name: some View {
        Text(row.name)
            .atlasTextStyle(.callout)
            .strikethrough()
            .foregroundStyle(Palette.label3)
    }

    @ViewBuilder
    private var controls: some View {
        Pill(text: String(localized: "Left out", comment: "kind:pill · Analytics Break It Down"))
        Button(String(localized: "Include Again", comment: "kind:button"), action: onInclude)
            .plainButton()
            .accessibilityIdentifier("analytics.breakdown.includeAgain.\(row.id)")
    }

    private func text(_ column: BreakdownColumn) -> String {
        if let rate = row.rate(column) { return rate.text }
        return BreakdownTableView.text(column, totals: row.totals, subscribers: nil, after: nil)
    }
}
