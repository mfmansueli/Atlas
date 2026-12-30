//
//  WaysToPayTableHeader.swift
//  Atlas
//

import SwiftUI

/// The column names of a Ways to Pay table: the first at the leading edge,
/// the prices at the trailing one.
struct WaysToPayTableHeader: View {
    let titles: [String]
    /// Room for the remove button under it.
    var hasRemoveColumn = false

    var body: some View {
        VStack(spacing: Spacing.xSmall) {
            HStack(spacing: Spacing.medium) {
                ForEach(Array(titles.enumerated()), id: \.offset) { index, title in
                    Text(title)
                        .atlasTextStyle(.subheadline)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .waysToPayCell(isFirst: index == 0)
                }
                if hasRemoveColumn {
                    Color.clear
                        .frame(width: Metrics.payRemoveColumnWidth, height: 1)
                }
            }
            .foregroundStyle(Palette.label2)
            Divider()
        }
        .accessibilityHidden(true)
    }
}
