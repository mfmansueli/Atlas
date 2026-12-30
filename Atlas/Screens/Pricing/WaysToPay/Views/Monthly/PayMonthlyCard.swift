//
//  PayMonthlyCard.swift
//  Atlas
//

import SwiftUI

/// "Pay monthly, stay 12 months" (README-DS §26): off, being set up, waiting
/// in Review & Push, on the App Store, or with new prices on their way.
struct PayMonthlyCard: View {
    @Bindable var viewModel: PricingViewModel
    let product: PricingProduct
    let ways: WaysToPay
    /// One line, under a card with prices on their way.
    var isCompact = false

    var body: some View {
        let state = viewModel.waysToPayState(.monthly, product: product)
        WayToPayCard(way: .monthly, detail: detail, pill: pill(state)) {
            actions(state)
        } content: {
            content(state)
        }
    }

    private var plan: MonthlyPlan { ways.monthly.value ?? MonthlyPlan() }

    /// Nobody could choose it anywhere the subscription is sold.
    private var isImpossible: Bool { ways.monthlyTerritoryIDs.isEmpty && !plan.isOffered }

    private var detail: String {
        isImpossible
            ? String(localized: "Apple doesn’t offer it in any country this subscription is sold in.", comment: "kind:description")
            : String(
                localized: "People pay every month and commit to a year. Apple doesn’t offer it in the United States or Singapore.",
                comment: "kind:description"
            )
    }

    private func pill(_ state: WaysToPayCardState) -> WayToPayPill? {
        switch state {
        case .reading, .unread: nil
        case .off: .off
        case .editing: plan.isOffered ? .live : nil
        case .notPushed: .notPushed
        case .live: .live
        case let .scheduled(day): .changes(on: day)
        }
    }

    @ViewBuilder
    private func actions(_ state: WaysToPayCardState) -> some View {
        switch state {
        case .reading, .unread:
            EmptyView()
        case .off:
            if !isImpossible {
                Button(String(localized: "Set Up…", comment: "kind:button")) { edit() }
                    .secondaryButton()
                    .accessibilityLabel(Text("Set up \(WayToPay.monthly.title)", comment: "kind:accessibility-label"))
                    .accessibilityIdentifier("waysToPay.monthly.setUp")
            }
        case .editing:
            Button(String(localized: "Choose Countries…", comment: "kind:button")) { viewModel.waysToPay.isChoosingCountries = true }
                .secondaryButton()
                .accessibilityIdentifier("waysToPay.monthly.countries")
        case let .notPushed(change):
            WayToPayQueuedActions(viewModel: viewModel, product: product, way: .monthly, change: change)
        case .live:
            WayToPayEditButton(way: .monthly) { edit() }
        case .scheduled:
            WayToPayCancelButton(way: .monthly) { viewModel.waysToPay.confirmation = .cancelMonthly }
        }
    }

    @ViewBuilder
    private func content(_ state: WaysToPayCardState) -> some View {
        switch state {
        case .reading:
            WaysToPaySkeletonRows()
        case let .unread(copy):
            WayToPayUnread(viewModel: viewModel, product: product, copy: copy)
        case .off:
            suggestion
        case .editing:
            if let editor = viewModel.waysToPay.monthlyEditor { MonthlyPlanForm(viewModel: viewModel, editor: editor) }
        case let .notPushed(change):
            queued(change)
        case .live:
            if isCompact {
                line(compactText)
            } else {
                MonthlyPriceTable(ways: ways, territoryIDs: plan.territoryIDs)
                line(String(
                    localized: "In \(WaysToPayText.countries(plan.territoryIDs.count)). People choose between the two when they subscribe.",
                    comment: "kind:hint · the value reads “173 countries”"
                ))
            }
            suggestion
        case let .scheduled(day):
            nextTable(plan.nextPrices.mapValues(\.price), day: day)
            line(WaysToPayText.scheduledNote)
        }
    }

    @ViewBuilder
    private var suggestion: some View {
        if !isImpossible, let suggestion = viewModel.waysToPaySuggestion(.monthly, productID: product.id) {
            WaysToPaySuggestionBox(viewModel: viewModel, product: product, suggestion: suggestion)
        }
    }

    @ViewBuilder
    private func queued(_ change: PendingChange) -> some View {
        if let draft = change.waysToPay?.monthly, plan.isOffered, let day = draft.startDay {
            nextTable(draft.prices.mapValues(\.price), day: day)
            line(WaysToPayText.notPushedNote)
        } else {
            line(change.creation?.detail ?? change.newValue)
        }
    }

    private func nextTable(_ next: [String: Decimal], day: String) -> some View {
        let rows = WaysToPayNextRow.monthly(today: plan.prices.mapValues(\.price), next: next).filter { !$0.isSame }
        return WaysToPayNextTable(
            firstColumn: String(localized: "Country or region", comment: "kind:column"), rows: Array(rows.prefix(Self.mostRows)), day: day
        ) { WaysToPayText.currency($0.id) }
    }

    /// The rest is in Review & Push, country by country.
    private static let mostRows = 6

    /// "In 173 countries, from €3.99 a month in Germany."
    private var compactText: String {
        let id = MonthlyPlanEditor.firstTerritory(in: ways, plan: plan)
        let countries = WaysToPayText.countries(plan.territoryIDs.count)
        guard let price = plan.prices[id]?.price else {
            return String(localized: "In \(countries).", comment: "kind:hint · the value reads “173 countries”")
        }
        return String(
            localized: "In \(countries), from \(WaysToPayText.currency(id).format(price)) a month in \(WaysToPayText.sentencePlace(id)).",
            comment: "kind:hint · the first value reads “173 countries”"
        )
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("waysToPay.monthly.line")
    }

    private func edit() {
        Task { await viewModel.editWay(.monthly, product: product) }
    }
}
