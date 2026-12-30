//
//  GroupPriceForm.swift
//  Atlas
//

import SwiftUI

/// Setting up or changing "Lower price for groups": from how many seats each
/// step starts and what a seat costs there, with an example that follows
/// what's typed.
struct GroupPriceForm: View {
    @Bindable var viewModel: PricingViewModel
    @Bindable var editor: GroupPricesEditor

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            if !editor.isNew {
                WaysToPayStartsRow(way: .groups, startDay: $editor.startDay, today: viewModel.today(), fewestDays: editor.fewestDays)
            }
            Text("Prices in \(WaysToPayText.sentencePlace(editor.territoryID)). Apple fills in the other countries from them.", comment: "kind:hint")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("waysToPay.groups.country")
            table
            if let failure = editor.failure {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                    ErrorCopyMessage(copy: failure)
                    Button(String(localized: "Try Again", comment: "kind:button")) { Task { await editor.load() } }
                        .secondaryButton()
                        .accessibilityIdentifier("waysToPay.groups.tryAgain")
                }
            }
            if let example {
                Text(example)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("waysToPay.groups.example")
            }
            if editor.isNew || editor.isRemoval {
                // Said before it's added: App Store Connect's website can't
                // change these prices after this.
                InlineMessage(
                    text: editor.isRemoval ? WaysToPayChangeFactory.unlocksText : WaysToPayChangeFactory.locksText,
                    systemImage: "info.circle", tint: Palette.label2
                )
                .accessibilityIdentifier("waysToPay.groups.locks")
            }
            WaysToPayFormFooter(
                way: .groups,
                problem: editor.problemText,
                stop: viewModel.waysToPay.stops[.groups] ?? viewModel.waysToPayStop(productID: editor.product.id),
                text: footer,
                isWorking: editor.isFilling,
                canAdd: editor.canAdd,
                onCancel: { viewModel.waysToPay.close(.groups) },
                onAdd: { Task { await viewModel.addWay(.groups, product: editor.product) } },
                extra: { addStep }
            )
        }
    }

    @ViewBuilder
    private var addStep: some View {
        if editor.canAddStep {
            Button(String(localized: "Add a Step", comment: "kind:button")) { editor.addStep() }
                .secondaryButton()
                .disabled(editor.isLoading)
                .accessibilityIdentifier("waysToPay.groups.addStep")
        }
    }

    private var table: some View {
        VStack(spacing: 0) {
            WaysToPayTableHeader(titles: columns, hasRemoveColumn: true)
            HStack(spacing: Spacing.medium) {
                Text(WaysToPayText.theFirst)
                    .fontWeight(.semibold)
                    .waysToPayCell(isFirst: true)
                Text(editor.currency.format(editor.first))
                    .monospacedDigit()
                    .waysToPayCell()
                Text(verbatim: "—")
                    .foregroundStyle(Palette.label2)
                    .waysToPayCell()
                    .accessibilityHidden(true)
                Color.clear
                    .frame(width: Metrics.payRemoveColumnWidth, height: 1)
            }
            .atlasTextStyle(.callout)
            .frame(minHeight: Metrics.payTableRowHeight)
            .accessibilityElement(children: .combine)
            Divider()
            if editor.isLoading, editor.steps.isEmpty {
                WaysToPaySkeletonRows()
                    .padding(.vertical, Spacing.medium)
            }
            ForEach(editor.steps) { step in
                GroupPriceStepRow(editor: editor, step: step, range: editor.range(of: step), isLast: step.id == editor.steps.last?.id)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Price per seat", comment: "kind:accessibility-label"))
    }

    private var columns: [String] {
        [
            String(localized: "From how many seats", comment: "kind:column"),
            (editor.product.period ?? .oneYear).eachSeatTitle,
            String(localized: "Less than the first", comment: "kind:column"),
        ]
    }

    private var example: String? {
        guard let steps = editor.exampleSteps else { return nil }
        return GroupPriceExample(seats: GroupPriceExample.seats(for: steps), first: editor.first, steps: steps)
            .text(editor.currency, period: (editor.product.period ?? .oneYear).priceSuffix, from: editor.startDay)
    }

    private var footer: String {
        guard editor.isNew || editor.hasChanges else { return String(localized: "Nothing changed yet.", comment: "kind:hint") }
        if editor.isRemoval { return String(localized: "Every seat costs the same again. People keep the seats they have.", comment: "kind:hint") }
        if editor.startDay != nil { return String(localized: "Until then, today’s prices stay.", comment: "kind:hint") }
        return String(
            localized: "\(editor.steps.count + 1) of \(GroupPriceRule.mostSteps) steps · up to \(GroupPriceRule.mostSeats) seats per person on the App Store",
            comment: "kind:hint"
        )
    }
}
