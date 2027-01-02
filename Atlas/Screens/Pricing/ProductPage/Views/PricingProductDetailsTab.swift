//
//  PricingProductDetailsTab.swift
//  Atlas
//

import SwiftUI

/// A product page's Details tab (board 73): type, product ID, subscription
/// group, its level there with Change Levels…, base price, where it's available and Family Sharing. A value
/// still being read is a grey line; a read that failed says so once under
/// the list, with Try Again.
struct PricingProductDetailsTab: View {
    let viewModel: PricingViewModel
    let product: PricingProduct

    var body: some View {
        let rows = viewModel.productDetails(for: product).rows
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Spacing.large, verticalSpacing: 0) {
                ForEach(rows) { row in
                    GridRow {
                        Text(row.title)
                            .foregroundStyle(Palette.label2)
                        value(row)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .atlasTextStyle(.callout)
                    .padding(.vertical, Spacing.medium)
                    // The level's row has a button of its own.
                    .accessibilityElement(children: row.kind == .level ? .contain : .combine)
                    .accessibilityIdentifier("pricing.product.details.\(row.id)")
                    if row.id != rows.last?.id {
                        Divider()
                            .gridCellColumns(2)
                    }
                }
            }
            .padding(.horizontal, Spacing.medium)
            .background(Palette.raised, in: shape)
            .overlay(shape.strokeBorder(Palette.separator, lineWidth: 0.5))
            if let failure = viewModel.productFacts.failure(for: product.id) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                    ErrorCopyMessage(copy: failure)
                    Spacer(minLength: Spacing.small)
                    Button("Try Again") { Task { await viewModel.loadProductFacts(for: product) } }
                        .accessibilityIdentifier("pricing.product.details.tryAgain")
                }
                .accessibilityIdentifier("pricing.product.details.error")
            }
        }
        .padding(.bottom, Spacing.large)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.product.details")
        .task(id: product.id) { await viewModel.loadProductFacts(for: product) }
    }

    @ViewBuilder
    private func value(_ row: PricingProductDetails.Row) -> some View {
        if row.kind == .level, let value = row.value {
            level(value, isNotPushed: row.isNotPushed)
        } else if let value = row.value {
            Text(value)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            SkeletonBlock(width: 140)
        }
    }

    /// "Level 2 · below Lumen Plus Annual", Not pushed, and the order of the
    /// whole group when there's more than one plan to put in order.
    private func level(_ value: String, isNotPushed: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Text(value)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("pricing.product.details.level.value")
            if isNotPushed {
                Pill(text: String(localized: "Not pushed"), style: .accent)
                    .fixedSize()
                    .accessibilityIdentifier("pricing.product.details.level.notPushed")
            }
            Spacer(minLength: Spacing.small)
            if viewModel.subscriptionLevels(containing: product)?.canOrder == true {
                Button(String(localized: "Change Levels…", comment: "kind:button · the order of plans in a subscription group")) {
                    viewModel.openLevels(of: product)
                }
                .secondaryButton()
                .controlSize(.small)
                .fixedSize()
                .accessibilityIdentifier("pricing.product.details.level.change")
            }
        }
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }
}
