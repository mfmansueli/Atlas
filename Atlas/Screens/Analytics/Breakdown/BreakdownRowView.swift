//
//  BreakdownRowView.swift
//  Atlas
//

import SwiftUI

/// One row of the breakdown table. Selecting it opens the inspector. A
/// custom product page's row has Open Page, which opens it in Custom
/// Product Pages.
struct BreakdownRowView: View {
    let row: BreakdownRow
    let layout: BreakdownColumnLayout
    let table: BreakdownTable
    let isSelected: Bool
    var onOpenPage: (() -> Void)?
    let onSelect: () -> Void

    /// The room Open Page takes at the end of the name column.
    private static let openPageWidth: CGFloat = 92
    /// In the compact table Open Page goes under the name, which keeps the
    /// column's whole width.
    private var opensBelow: Bool { onOpenPage != nil && layout.isCompact }

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 0) {
                HStack(spacing: Spacing.small) {
                    if let region = row.regionCode { FlagTile(regionCode: region) }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(row.name).atlasTextStyle(.callout)
                        if let detail = row.detail {
                            Text(detail).atlasTextStyle(.subheadline).foregroundStyle(Palette.label2)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, Spacing.xxSmall)
                .padding(.bottom, opensBelow ? Spacing.xxLarge : 0)
                .padding(.trailing, onOpenPage == nil || opensBelow ? 0 : Self.openPageWidth)
                .frame(minWidth: BreakdownColumnLayout.nameMinimum, maxWidth: .infinity, alignment: .leading)
                ForEach(layout.columns) { column in
                    cell(column)
                        .frame(width: layout.width(of: column), alignment: .trailing)
                        .frame(minHeight: rowHeight, maxHeight: .infinity)
                        .background(layout.isHighlighted(column) ? Palette.accentTint : Color.clear)
                }
            }
            // The tinted column is as tall as a name on two lines.
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Spacing.medium)
            .frame(minHeight: rowHeight)
            .background(isSelected ? Palette.accentTint : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(row.name))
        .accessibilityValue(Text(accessibilityValue))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("analytics.breakdown.row.\(row.id)")
        // Beside the row's button, not in it: a button can't hold another.
        .overlay(alignment: opensBelow ? .bottomLeading : .trailing) {
            if let onOpenPage {
                Button("Open Page", action: onOpenPage)
                    .controlSize(.regular)
                    .help(Text("Open in Custom Product Pages"))
                    .accessibilityLabel(Text("Open this product page"))
                    .accessibilityIdentifier("analytics.breakdown.openPage.\(row.id)")
                    .padding(.trailing, opensBelow ? 0 : Spacing.medium + Spacing.small + layout.columns.reduce(0) { $0 + layout.width(of: $1) })
                    .padding(.leading, opensBelow ? Spacing.medium : 0)
                    .padding(.bottom, opensBelow ? Spacing.xxSmall : 0)
            }
        }
    }

    /// A row with a second line is taller.
    private var rowHeight: CGFloat { row.detail == nil ? 30 : 38 }

    @ViewBuilder
    private func cell(_ column: BreakdownColumn) -> some View {
        if let rate = row.rate(column) {
            RateLabel(
                rate: rate,
                detail: row.unknownText(column) ?? rate.detail(averageName: String(localized: "The app"), average: average(column))
            )
        } else {
            Text(text(column))
                .atlasTextStyle(.callout)
                .monospacedDigit()
                .lineLimit(1)
                .foregroundStyle(text(column) == "—" ? Palette.label3 : Palette.label)
        }
    }

    private func average(_ column: BreakdownColumn) -> Double? {
        switch column {
        case .viewRate: table.totals.fraction(.pageViews)
        case .downloadRate: table.totals.fraction(.downloads)
        case .startRate: table.totals.startFraction
        default: nil
        }
    }

    private func text(_ column: BreakdownColumn) -> String {
        BreakdownTableView.text(column, totals: row.totals, subscribers: row.subscribers, after: row.afterDownload)
    }

    private var accessibilityValue: String {
        layout.columns.map { column in
            let value = row.rate(column)?.text ?? text(column)
            return "\(column.title) \(value)"
        }
        .joined(separator: ", ")
    }
}
