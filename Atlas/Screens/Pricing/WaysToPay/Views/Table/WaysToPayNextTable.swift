//
//  WaysToPayNextTable.swift
//  Atlas
//

import SwiftUI

/// Today's prices beside the ones on their way: "Seats · Today · From Jan 15
/// · Change".
struct WaysToPayNextTable: View {
    let firstColumn: String
    let rows: [WaysToPayNextRow]
    /// The new prices' day; nil is as soon as Apple allows.
    let day: String?
    let currency: (WaysToPayNextRow) -> CurrencyFormat

    var body: some View {
        VStack(spacing: 0) {
            WaysToPayTableHeader(titles: columns)
            ForEach(rows) { row in
                let format = currency(row)
                WaysToPayTableRow(
                    columns: columns,
                    values: [row.title, row.today.map(format.format) ?? "—", row.next.map(format.format) ?? "—", row.changeText(format)],
                    dimmed: row.isSame ? [3] : [],
                    isLast: row.id == rows.last?.id
                )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Prices now and next", comment: "kind:accessibility-label"))
    }

    private var columns: [String] {
        [
            firstColumn,
            String(localized: "Today", comment: "kind:column"),
            day.map { String(localized: "From \(WaysToPayText.shortDay($0))", comment: "kind:label") }
                ?? String(localized: "After you push", comment: "kind:column"),
            String(localized: "Change", comment: "kind:column"),
        ]
    }
}
