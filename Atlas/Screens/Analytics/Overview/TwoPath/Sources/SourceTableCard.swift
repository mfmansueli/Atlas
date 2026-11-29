//
//  SourceTableCard.swift
//  Atlas
//

import SwiftUI

/// By source (board 95): each source with its own downloads per
/// impression. App Referrer and Web Referrer have no impressions, so they
/// say so and give the page-view fraction; a small count is a bound with
/// Too few; the total is "Not a rate". Under 700 pt Impressions and Page
/// views hide.
struct SourceTableCard: View {
    let report: TwoPathReport

    @State private var width: CGFloat = 0

    private var isCompact: Bool { width > 0 && width < Metrics.sourceTableCompactWidth }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(String(localized: "By source", comment: "kind:card-title · Analytics"))
                    .atlasTextStyle(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(String(
                    localized: "The headline compares each source with itself. Totals mix sources with and without impressions.",
                    comment: "kind:description · Analytics By source"
                ))
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
            }
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Spacing.medium, verticalSpacing: Spacing.small) {
                header
                Divider()
                ForEach(report.rows) { row in
                    SourceTableRow(row: row, isCompact: isCompact)
                }
                Divider()
                SourceTableRow(row: report.total, isCompact: isCompact)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(String(localized: "Downloads per impression by source", comment: "kind:accessibility-label · Analytics By source")))
            .accessibilityIdentifier("analytics.sources.table")
            if let note = report.sourcesNote {
                Text(note)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("analytics.sources.note")
            }
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
        .accessibilityIdentifier("analytics.sources")
    }

    private var header: some View {
        GridRow {
            column(String(localized: "Source", comment: "kind:column · Analytics By source"))
            if !isCompact {
                column(String(localized: "Impressions", comment: "kind:column · Analytics By source")).gridColumnAlignment(.trailing)
                column(String(localized: "Page views", comment: "kind:column · Analytics By source")).gridColumnAlignment(.trailing)
            }
            column(String(localized: "Downloads", comment: "kind:column · Analytics By source")).gridColumnAlignment(.trailing)
            column(String(localized: "Downloads per impression", comment: "kind:column · Analytics By source"))
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func column(_ title: String) -> some View {
        Text(title)
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .lineLimit(1)
    }
}
