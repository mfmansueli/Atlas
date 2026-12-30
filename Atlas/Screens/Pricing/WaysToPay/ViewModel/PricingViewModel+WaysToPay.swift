//
//  PricingViewModel+WaysToPay.swift
//  Atlas
//

import Foundation

/// Ways to Pay, a subscription's second tab: reading what's on, setting it
/// up and sending it to Review & Push.
extension PricingViewModel {
    /// The tab shows: reads what App Store Connect has, once.
    func loadWaysToPay(for product: PricingProduct) async {
        waysToPay.open(product.id)
        await waysToPay.load(product, transport: setup.transport)
    }

    /// Try Again: what couldn't be read may be a part of it.
    func reloadWaysToPay(for product: PricingProduct) async {
        waysToPay.forget()
        await loadWaysToPay(for: product)
    }

    func queuedWay(_ way: WayToPay, productID: String) -> PendingChange? {
        queue.change(id: way.changeID(subscriptionID: productID))
    }

    func waysToPayState(_ way: WayToPay, product: PricingProduct) -> WaysToPayCardState {
        guard let ways = waysToPay.state(for: product.id).value else { return .reading }
        // Accept works the prices out behind the suggestion; the card only
        // opens when something needs the person.
        let isAccepting = waysToPaySuggestion(way, productID: product.id).map { waysToPay.accepting.contains($0.id) } ?? false
        return .make(way, ways: ways, queued: queuedWay(way, productID: product.id), isEditing: waysToPay.isEditing(way) && !isAccepting)
    }

    /// The tab's cards, in order.
    func waysToPayOrder(_ ways: WaysToPay, product: PricingProduct) -> WaysToPayOrder {
        let states = WayToPay.allCases.map { ($0, waysToPayState($0, product: product)) }
        let moving = states.filter { _, state in
            switch state {
            case .scheduled: true
            case let .notPushed(change): change.waysToPay?.changesOnADay == true
            case .reading, .unread, .off, .editing, .live: false
            }
        }
        return WaysToPayOrder(
            isYearly: ways.isYearly || ways.monthly.value?.isOffered == true,
            editing: states.first { $0.1 == .editing }?.0,
            moving: Set(moving.map(\.0))
        )
    }

    func waysToPaySuggestion(_ way: WayToPay, productID: String) -> WaysToPaySuggestion? {
        waysToPay.suggestions.suggestion(for: app.id, productID: productID, way: way)
    }

    /// The purple count on the tab: ideas for a card that's off, and not
    /// waiting in Review & Push already.
    func waysToPaySuggestionCount(productID: String) -> Int {
        openWaysToPaySuggestions(productID: productID).count
    }

    func openWaysToPaySuggestions(productID: String) -> [WaysToPaySuggestion] {
        WayToPay.allCases.compactMap { way in
            queuedWay(way, productID: productID) == nil ? waysToPaySuggestion(way, productID: productID) : nil
        }
    }

    /// Why no price of the subscription can be set in Prices by Country now.
    func waysToPayWait(productID: String) -> String? {
        WaysToPayWait.stop(in: queue, productID: productID)
    }

    /// From a country's price that can't change alone.
    func openWaysToPay(productID _: String) {
        pricesByCountry.popover = nil
        productRoute?.tab = .waysToPay
    }

    /// The group's 1-year subscription, for one that renews sooner.
    func yearlySibling(of product: PricingProduct) -> PricingProduct? {
        catalog?.siblings(of: product).first { $0.period == .oneYear }
    }

    // MARK: - Editing

    /// Set Up… and Edit…: what's on, or what waits in Review & Push.
    func editWay(_ way: WayToPay, product: PricingProduct, startingFrom suggestion: WaysToPaySuggestion? = nil) async {
        guard let ways = waysToPay.state(for: product.id).value, let reader = waysToPay.reading(setup.transport) else { return }
        let queued = queuedWay(way, productID: product.id)?.waysToPay
        waysToPay.stops[way] = nil
        switch way {
        case .monthly:
            let editor = MonthlyPlanEditor(
                product: product, ways: ways, reader: reader, queued: suggestion == nil ? queued?.monthly : nil, territoryID: suggestion?.territoryID
            )
            waysToPay.monthlyEditor = editor
            if let suggestion { fill(editor, from: suggestion) }
            await editor.load()
        case .groups:
            let editor = groupsEditor(product: product, ways: ways, reader: reader, queued: suggestion == nil ? queued?.groups : nil, suggestion: suggestion)
            waysToPay.groupsEditor = editor
            await editor.load()
        }
    }

    private func fill(_ editor: MonthlyPlanEditor, from suggestion: WaysToPaySuggestion) {
        editor.setPrice(suggestion.monthlyPrice)
        if let ids = suggestion.territoryIDs { editor.choose(Set(ids), isEverywhere: false) }
    }

    private func groupsEditor(
        product: PricingProduct, ways: WaysToPay, reader: any WaysToPayReading, queued: GroupPricesDraft?, suggestion: WaysToPaySuggestion?
    ) -> GroupPricesEditor {
        let services = services
        let commission = strategy.commission
        let editor = GroupPricesEditor(
            product: product, ways: ways, reader: reader, queued: queued, territoryID: suggestion?.territoryID, today: today
        ) { territoryIDs in
            try await services.ladders(for: product, territoryIDs: territoryIDs, commission: commission)
        }
        if let suggestion { editor.steps = suggestion.steps.map { GroupPriceDraftStep(fromSeats: $0.fromSeats, price: $0.price) } }
        return editor
    }

    // MARK: - Adding

    /// Why nothing about how people pay this subscription can be added now:
    /// its prices by country wait in Review & Push, and Apple keeps one new
    /// price per country at a time.
    func waysToPayStop(productID: String) -> String? {
        let waiting = queue.changes(for: app.id, section: .subscriptionPricing).count { ownsCountryChange($0, productID: productID) }
        guard waiting > 0 else { return nil }
        return waiting == 1
            ? String(localized: "A country’s new price waits in Review & Push. Push or undo it first.", comment: "kind:error")
            : String(localized: "\(waiting) countries’ new prices wait in Review & Push. Push or undo them first.", comment: "kind:error")
    }

    /// The card's Add to Review & Push.
    func addWay(_ way: WayToPay, product: PricingProduct, source: ChangeSource = .you) async {
        guard let ways = waysToPay.state(for: product.id).value else { return }
        waysToPay.stops[way] = nil
        if let stop = waysToPayStop(productID: product.id) {
            waysToPay.stops[way] = stop
            return
        }
        let factory = WaysToPayChangeFactory(appID: app.id, product: product, ways: ways, source: source)
        let change: PendingChange?
        switch way {
        case .monthly:
            guard let draft = waysToPay.monthlyEditor?.draft else { return }
            change = factory.monthly(draft)
        case .groups:
            if let stop = plainScheduleStop(ways) {
                waysToPay.stops[way] = stop
                return
            }
            guard let draft = await waysToPay.groupsEditor?.draft() else { return }
            change = factory.groups(draft)
        }
        waysToPay.close(way)
        guard let change else { return }
        queueWay(change, product: product, toast: addedText(change, product: product))
    }

    /// A new price without steps is scheduled somewhere, and steps would
    /// take its place.
    private func plainScheduleStop(_ ways: WaysToPay) -> String? {
        guard let first = ways.plainScheduledTerritoryIDs.min(), let day = ways.scheduled[first]?.startDay else { return nil }
        return String(
            localized: "\(WaysToPayText.startingPlace(first)) has a new price from \(WaysToPayText.day(day)). Cancel it in Prices by Country, or wait for it.",
            comment: "kind:error"
        )
    }

    /// The confirmation's red button.
    func confirmWaysToPay(_ confirmation: WaysToPayConfirmation, product: PricingProduct) {
        waysToPay.confirmation = nil
        guard let ways = waysToPay.state(for: product.id).value else { return }
        let factory = WaysToPayChangeFactory(appID: app.id, product: product, ways: ways)
        let change = switch confirmation {
        case .stopMonthly: factory.stopMonthly()
        case .cancelMonthly: factory.cancelMonthly()
        case .cancelGroups: factory.cancelGroups()
        }
        guard let change, let way = change.waysToPay?.way else { return }
        waysToPay.close(way)
        let text = confirmation == .stopMonthly
            ? String(localized: "Monthly payments stop when you push.", comment: "kind:toast")
            : String(localized: "The new prices are canceled when you push.", comment: "kind:toast")
        queueWay(change, product: product, toast: text)
    }

    /// Discards what waits for the card: it shows App Store Connect's again.
    func undoWay(_ way: WayToPay, product: PricingProduct) {
        queue.discard(id: way.changeID(subscriptionID: product.id))
    }

    private func queueWay(_ change: PendingChange, product _: PricingProduct, toast text: String) {
        let before = queue.change(id: change.id)
        queue.upsert(change)
        toastUndo = { [weak self] in
            guard let self else { return }
            queue.discard(id: change.id)
            if let before { queue.upsert(before) }
        }
        toast = ToastMessage(text: text, canUndo: true, actionTitle: String(localized: "Review & Push", comment: "kind:button"))
    }

    private func addedText(_ change: PendingChange, product: PricingProduct) -> String {
        let other: WayToPay = change.waysToPay?.way == .monthly ? .groups : .monthly
        if queuedWay(other, productID: product.id) != nil {
            return String(localized: "Both are in Review & Push. Nothing is sent yet.", comment: "kind:toast")
        }
        switch change.waysToPay {
        case let .groups(draft) where draft.isRemoval:
            return String(localized: "The group prices go when you push. Nothing is sent yet.", comment: "kind:toast")
        case let .groups(draft):
            return draft.startDay.map {
                String(localized: "New group prices for \(WaysToPayText.day($0)) added. Nothing is sent yet.", comment: "kind:toast")
            } ?? String(localized: "Group prices added. Nothing is sent yet.", comment: "kind:toast")
        default:
            return String(localized: "Monthly payments added. Nothing is sent yet.", comment: "kind:toast")
        }
    }

    // MARK: - Suggestions

    /// Accept: works out every country's price, then queues it as the
    /// assistant's change. What Apple would refuse opens in the card with
    /// the reason instead.
    func acceptWaysToPaySuggestion(_ suggestion: WaysToPaySuggestion, product: PricingProduct) async {
        waysToPay.accepting.insert(suggestion.id)
        defer { waysToPay.accepting.remove(suggestion.id) }
        await editWay(suggestion.way, product: product, startingFrom: suggestion)
        await waysToPay.monthlyEditor?.finishFilling()
        await addWay(suggestion.way, product: product, source: .assistant(client: suggestion.source))
        let id = suggestion.way.changeID(subscriptionID: product.id)
        guard queue.change(id: id)?.source == .assistant(client: suggestion.source) else { return }
        queue.attach(suggestion.layers, to: id)
        waysToPay.suggestions.remove(from: app.id) { $0.id == suggestion.id }
    }

    /// Show Prices: the card opens with the suggested values, to change or
    /// add.
    func showWaysToPaySuggestion(_ suggestion: WaysToPaySuggestion, product: PricingProduct) async {
        await editWay(suggestion.way, product: product, startingFrom: suggestion)
    }

    func dismissWaysToPaySuggestion(_ suggestion: WaysToPaySuggestion) {
        waysToPay.suggestions.remove(from: app.id) { $0.id == suggestion.id }
        toastUndo = { [weak self] in
            guard let self else { return }
            waysToPay.suggestions.add(suggestion, for: app.id)
        }
        toast = ToastMessage(text: String(localized: "Suggestion dismissed.", comment: "kind:toast"), canUndo: true)
    }

    // MARK: - Change the App

    /// Asks the assistant to write what the app needs before people see it.
    func changeAppForWay(_ way: WayToPay, product: PricingProduct) {
        ChangeAppStore.shared.present(WaysToPayAppChange(way: way, product: product).request(app: app))
    }
}
