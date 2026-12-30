//
//  GroupPriceStepRow.swift
//  Atlas
//

import SwiftUI

/// One step being edited: from how many seats, each seat's price, how much
/// less than the first that is, and the button that takes it out.
struct GroupPriceStepRow: View {
    let editor: GroupPricesEditor
    let step: GroupPriceDraftStep
    /// "2 to 9", as the steps stand.
    let range: String
    let isLast: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Spacing.medium) {
                HStack(spacing: Spacing.small) {
                    GroupSeatsField(seats: step.fromSeats, isWrong: isWrong(.seats)) { editor.setSeats($0, of: step.id) }
                        .accessibilityIdentifier("waysToPay.groups.seats.\(position)")
                    Text(range)
                        .foregroundStyle(Palette.label2)
                }
                .waysToPayCell(isFirst: true)
                WaysToPayPriceField(
                    label: String(localized: "\(range) seats, price per seat", comment: "kind:field-label · the value reads “2 to 9”"),
                    price: step.price, currency: editor.currency, isWrong: isWrong(.price),
                    onChange: { editor.setPrice($0, of: step.id) }, onSettle: { editor.settlePrice(of: step.id) }
                )
                .accessibilityIdentifier("waysToPay.groups.price.\(position)")
                .waysToPayCell()
                Text(less)
                    .monospacedDigit()
                    .waysToPayCell()
                    .accessibilityLabel(Text("Less than the first: \(less)", comment: "kind:accessibility-label"))
                Button {
                    editor.remove(step.id)
                } label: {
                    Image(systemName: "xmark")
                        .imageScale(.small)
                }
                .plainButton()
                .frame(width: Metrics.payRemoveColumnWidth)
                .help(removeLabel)
                .accessibilityLabel(removeLabel)
                .accessibilityIdentifier("waysToPay.groups.remove.\(position)")
            }
            .atlasTextStyle(.callout)
            .lineLimit(1)
            .frame(minHeight: Metrics.payFieldRowHeight)
            if !isLast { Divider() }
        }
        .accessibilityElement(children: .contain)
    }

    private var position: Int { (editor.steps.firstIndex { $0.id == step.id } ?? 0) + 1 }

    private var less: String {
        step.price.map { WaysToPayText.lessThanFirst($0, first: editor.first) } ?? "—"
    }

    private var removeLabel: String {
        String(localized: "Remove the price for \(range) seats", comment: "kind:accessibility-label · the value reads “2 to 9”")
    }

    private func isWrong(_ field: GroupPriceProblem.Field) -> Bool {
        editor.problem?.stepID == step.id && editor.problem?.field == field
    }
}
