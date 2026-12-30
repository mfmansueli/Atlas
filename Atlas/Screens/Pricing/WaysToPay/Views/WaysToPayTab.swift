//
//  WaysToPayTab.swift
//  Atlas
//

import SwiftUI

/// Ways to Pay, a subscription's second tab in Pricing (README-DS §26):
/// paying monthly for 12 months and lower prices for groups, a card each and
/// off until they're set up. The one being set up has the page to itself.
struct WaysToPayTab: View {
    @Bindable var viewModel: PricingViewModel
    let product: PricingProduct

    var body: some View {
        @Bindable var waysToPay = viewModel.waysToPay
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                content
            }
            .padding(.bottom, Spacing.large)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.product.waysToPay")
        .task(id: ReadID(productID: product.id, generation: viewModel.waysToPay.generation)) { await viewModel.loadWaysToPay(for: product) }
        .sheet(isPresented: $waysToPay.isChoosingCountries) {
            if let editor = viewModel.waysToPay.monthlyEditor {
                MonthlyCountriesSheet(editor: editor) { viewModel.waysToPay.isChoosingCountries = false }
            }
        }
        .sheet(item: $waysToPay.confirmation) { confirmation in
            WaysToPayConfirmationSheet(confirmation: confirmation, day: day(of: confirmation)) {
                viewModel.waysToPay.confirmation = nil
            } onConfirm: {
                viewModel.confirmWaysToPay(confirmation, product: product)
            }
        }
    }

    private struct ReadID: Hashable {
        var productID: PricingProduct.ID
        var generation: Int
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.waysToPay.state(for: product.id) {
        case .idle, .loading:
            Card { WaysToPaySkeletonRows() }
            Card { WaysToPaySkeletonRows() }
        case let .failed(message):
            Card {
                WayToPayUnread(
                    viewModel: viewModel, product: product,
                    copy: viewModel.waysToPay.failure(of: product.id) ?? AppleErrorCopy(summary: message, details: nil)
                )
            }
        case let .loaded(ways):
            if ways.prices.isEmpty {
                Card {
                    Text("Set a price in Prices by Country first.", comment: "kind:empty")
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                }
            } else {
                cards(ways)
            }
        }
    }

    @ViewBuilder
    private func cards(_ ways: WaysToPay) -> some View {
        let order = viewModel.waysToPayOrder(ways, product: product)
        ForEach(order.shown) { way in
            switch way {
            case .monthly:
                PayMonthlyCard(viewModel: viewModel, product: product, ways: ways, isCompact: order.isCompact(way))
            case .groups:
                GroupPriceCard(viewModel: viewModel, product: product, ways: ways, isCompact: order.isCompact(way))
            }
        }
        if let editing = order.editing {
            WayToPayAppNote(way: editing, viewModel: viewModel, product: product)
        } else if !ways.isYearly {
            yearlyNote
        }
    }

    /// Paying monthly for 12 months needs a 1-year subscription.
    private var yearlyNote: some View {
        let yearly = viewModel.yearlySibling(of: product)
        return WaysToPayNote(
            title: String(localized: "Paying monthly for 12 months is for yearly subscriptions", comment: "kind:label"),
            detail: yearly.map { String(localized: "You can offer it on \($0.name).", comment: "kind:hint") }
                ?? String(localized: "Add a 1-year subscription to this group to offer it.", comment: "kind:hint")
        ) {
            if let yearly {
                Button(String(localized: "Open \(yearly.name)", comment: "kind:button")) { viewModel.openProduct(yearly.id, tab: .waysToPay) }
                    .secondaryButton()
                    .accessibilityIdentifier("waysToPay.openYearly")
            }
        }
    }

    private func day(of confirmation: WaysToPayConfirmation) -> String? {
        guard let ways = viewModel.waysToPay.state(for: product.id).value else { return nil }
        return switch confirmation {
        case .stopMonthly: nil
        case .cancelMonthly: ways.monthly.value?.nextPrices.values.compactMap(\.startDay).min()
        case .cancelGroups: ways.scheduledGroups.values.compactMap(\.startDay).min()
        }
    }
}
