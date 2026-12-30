//
//  WaysToPayTableRow.swift
//  Atlas
//

import SwiftUI

/// One line to read in a Ways to Pay table. VoiceOver says it with the
/// column names: "Germany. All at once €39.99, each month €3.99".
struct WaysToPayTableRow: View {
    let columns: [String]
    let values: [String]
    /// A price that isn't offered, or nothing that changes.
    var isDimmed = false
    /// Columns to dim alone.
    var dimmed: Set<Int> = []
    var isLast = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Spacing.medium) {
                ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                    Text(value)
                        .atlasTextStyle(.callout)
                        .fontWeight(index == 0 ? .semibold : .regular)
                        .monospacedDigit()
                        .foregroundStyle(isDimmed || dimmed.contains(index) ? Palette.label2 : Palette.label)
                        .lineLimit(1)
                        .waysToPayCell(isFirst: index == 0)
                }
            }
            .frame(minHeight: Metrics.payTableRowHeight)
            if !isLast { Divider() }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(values.first ?? "")
        .accessibilityValue(spoken)
    }

    private var spoken: String {
        zip(columns, values).dropFirst().map { "\($0) \($1)" }.joined(separator: ", ")
    }
}

#Preview {
    let columns = ["Seats", "Each seat, a year", "Less than the first"]
    VStack(spacing: 0) {
        WaysToPayTableHeader(titles: columns)
        WaysToPayTableRow(columns: columns, values: ["The first", "$39.99", "—"])
        WaysToPayTableRow(columns: columns, values: ["2 to 9", "$35.99", "−10%"], isLast: true)
    }
    .padding()
}
