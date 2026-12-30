//
//  GroupPriceTable.swift
//  Atlas
//

import SwiftUI

/// The steps on the App Store, to read.
struct GroupPriceTable: View {
    let steps: [GroupPriceStep]
    let first: Decimal
    let currency: CurrencyFormat
    let period: SubscriptionPeriod

    var body: some View {
        VStack(spacing: 0) {
            WaysToPayTableHeader(titles: columns)
            WaysToPayTableRow(columns: columns, values: [WaysToPayText.theFirst, currency.format(first), "—"], dimmed: [2], isLast: steps.isEmpty)
            ForEach(Array(steps.enumerated()), id: \.element.fromSeats) { index, step in
                let next = index + 1 < steps.count ? steps[index + 1].fromSeats : nil
                WaysToPayTableRow(
                    columns: columns,
                    values: [
                        WaysToPayText.range(from: step.fromSeats, next: next), currency.format(step.price),
                        WaysToPayText.lessThanFirst(step.price, first: first),
                    ],
                    isLast: next == nil
                )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Price per seat", comment: "kind:accessibility-label"))
    }

    private var columns: [String] {
        [
            String(localized: "Seats", comment: "kind:column"), period.eachSeatTitle,
            String(localized: "Less than the first", comment: "kind:column"),
        ]
    }
}
