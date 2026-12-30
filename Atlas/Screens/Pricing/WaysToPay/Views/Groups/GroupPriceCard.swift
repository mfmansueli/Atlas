//
//  GroupPriceCard.swift
//  Atlas
//

import SwiftUI

/// "Lower price for groups" (README-DS §26): off, being set up, waiting in
/// Review & Push, on the App Store, or with new prices on their way.
struct GroupPriceCard: View {
    @Bindable var viewModel: PricingViewModel
    let product: PricingProduct
    let ways: WaysToPay
    var isCompact = false

    @State private var isChangingCountry = false

    var body: some View {
        let state = viewModel.waysToPayState(.groups, product: product)
        WayToPayCard(way: .groups, detail: detail, pill: pill(state)) {
            actions(state)
        } content: {
            content(state)
        }
    }

    private var detail: String {
        String(localized: "One person buys several seats and invites the others. Extra seats can cost less.", comment: "kind:description")
    }

    /// Why nobody can buy several seats, whatever the prices say.
    private var seatsOff: String? {
        guard !ways.sellsSeats else { return nil }
        return ways.isFamilySharable
            ? String(localized: "Family Sharing is on, so Apple doesn’t sell several seats of this subscription.", comment: "kind:hint")
            : String(localized: "Buying several seats is turned off for this subscription in App Store Connect.", comment: "kind:hint")
    }

    private func pill(_ state: WaysToPayCardState) -> WayToPayPill? {
        switch state {
        case .reading, .unread: nil
        case .off: .off
        case .editing: ways.hasGroupPrices ? .live : nil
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
            if seatsOff == nil {
                Button(String(localized: "Set Up…", comment: "kind:button")) { edit() }
                    .secondaryButton()
                    .accessibilityLabel(Text("Set up \(WayToPay.groups.title)", comment: "kind:accessibility-label"))
                    .accessibilityIdentifier("waysToPay.groups.setUp")
            }
        case .editing:
            Button(String(localized: "Change Country…", comment: "kind:button")) { isChangingCountry = true }
                .secondaryButton()
                .disabled(viewModel.waysToPay.groupsEditor?.isLoading ?? true)
                .popover(isPresented: $isChangingCountry, arrowEdge: .bottom) {
                    if let editor = viewModel.waysToPay.groupsEditor { GroupCountryPopover(editor: editor, isPresented: $isChangingCountry) }
                }
                .accessibilityIdentifier("waysToPay.groups.changeCountry")
        case let .notPushed(change):
            WayToPayQueuedActions(viewModel: viewModel, product: product, way: .groups, change: change)
        case .live:
            WayToPayEditButton(way: .groups) { edit() }
        case .scheduled:
            WayToPayCancelButton(way: .groups) { viewModel.waysToPay.confirmation = .cancelGroups }
        }
    }

    @ViewBuilder
    private func content(_ state: WaysToPayCardState) -> some View {
        if let seatsOff {
            // Prices that nobody can buy need the person; without any, it's
            // only why there's no Set Up….
            InlineMessage(
                text: seatsOff, systemImage: ways.hasGroupPrices ? StatusSymbol.needsYou.symbol : "info.circle",
                tint: ways.hasGroupPrices ? Palette.warn : Palette.label2
            )
            .accessibilityIdentifier("waysToPay.groups.seatsOff")
        }
        switch state {
        case .reading:
            WaysToPaySkeletonRows()
        case let .unread(copy):
            WayToPayUnread(viewModel: viewModel, product: product, copy: copy)
        case .off:
            suggestion
        case .editing:
            if let editor = viewModel.waysToPay.groupsEditor { GroupPriceForm(viewModel: viewModel, editor: editor) }
        case let .notPushed(change):
            queued(change)
        case .live:
            live
            suggestion
        case let .scheduled(day):
            let id = GroupPricesEditor.firstTerritory(among: Set(ways.scheduledGroups.keys))
            nextTable(ways.scheduledGroups[id]?.steps ?? [], nextFirst: ways.scheduledGroups[id]?.price, in: id, day: day)
            line(WaysToPayText.scheduledNote)
        }
    }

    @ViewBuilder
    private var suggestion: some View {
        if seatsOff == nil, let suggestion = viewModel.waysToPaySuggestion(.groups, productID: product.id) {
            WaysToPaySuggestionBox(viewModel: viewModel, product: product, suggestion: suggestion)
        }
    }

    @ViewBuilder
    private var live: some View {
        let id = GroupPricesEditor.firstTerritory(in: ways)
        if let price = ways.prices[id] {
            if isCompact {
                line(String(
                    localized: "From \(WaysToPayText.seats(price.steps)) seats, down to \(WaysToPayText.currency(id).format(price.steps.last?.price ?? price.price)) a seat in \(WaysToPayText.sentencePlace(id)).",
                    comment: "kind:hint · the first value reads “2, 10 and 50”"
                ))
            } else {
                GroupPriceTable(steps: price.steps, first: price.price, currency: WaysToPayText.currency(id), period: product.period ?? .oneYear)
                line(liveText)
            }
        }
    }

    private var liveText: String {
        ways.isYearly
            ? String(localized: "Only for people who pay all at once. Apple doesn’t sell seats on the monthly plan.", comment: "kind:hint")
            : String(localized: "Change its prices in Atlas. App Store Connect can’t while it has group prices.", comment: "kind:hint")
    }

    @ViewBuilder
    private func queued(_ change: PendingChange) -> some View {
        if let draft = change.waysToPay?.groups, ways.hasGroupPrices, let day = draft.startDay {
            nextTable(draft.steps, nextFirst: ways.prices[draft.territoryID]?.price, in: draft.territoryID, day: day)
            line(WaysToPayText.notPushedNote)
        } else {
            line(change.creation?.detail ?? change.newValue)
        }
    }

    @ViewBuilder
    private func nextTable(_ next: [GroupPriceStep], nextFirst: Decimal?, in id: String, day: String) -> some View {
        if let today = ways.prices[id] {
            let currency = WaysToPayText.currency(id)
            WaysToPayNextTable(
                firstColumn: String(localized: "Seats", comment: "kind:column"),
                rows: WaysToPayNextRow.groups(today: today.steps, next: next, first: today.price, nextFirst: nextFirst ?? today.price), day: day
            ) { _ in currency }
        }
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("waysToPay.groups.line")
    }

    private func edit() {
        Task { await viewModel.editWay(.groups, product: product) }
    }
}
