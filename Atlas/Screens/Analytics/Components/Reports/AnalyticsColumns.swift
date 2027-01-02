//
//  AnalyticsColumns.swift
//  Atlas
//

import SwiftUI

/// A table row (or its header) inside an `AnalyticsBox`: the first cell
/// takes what's left, the others the given widths, less in a narrow box
/// (`AnalyticsColumnsLayout`). A name too long for its column wraps, so it
/// always reads whole.
struct AnalyticsColumns: View {
    let cells: [AnyView]
    let widths: [CGFloat]
    var isHeader = false
    /// Off for a row with a button in it, which VoiceOver reaches itself.
    var isOneElement = true

    init(_ cells: [AnyView], widths: [CGFloat], isHeader: Bool = false, isOneElement: Bool = true) {
        self.cells = cells
        self.widths = widths
        self.isHeader = isHeader
        self.isOneElement = isOneElement
    }

    /// A header of plain titles.
    init(titles: [String], widths: [CGFloat]) {
        self.init(titles.map { AnyView(Text($0)) }, widths: widths, isHeader: true)
    }

    var body: some View {
        AnalyticsColumnsLayout(widths: widths) {
            ForEach(Array(cells.enumerated()), id: \.offset) { index, cell in
                cell.multilineTextAlignment(index == 0 ? .leading : .trailing)
            }
        }
        .font(isHeader ? .subheadline.weight(.semibold) : .callout)
        .foregroundStyle(isHeader ? Palette.label2 : Palette.label)
        .monospacedDigit()
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, isHeader ? Spacing.small : Spacing.xSmall)
        .accessibilityElement(children: isOneElement ? .combine : .contain)
    }
}
