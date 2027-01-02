//
//  InAppPurchaseCountryPrices.swift
//  Atlas
//

import Foundation

/// An in-app purchase's prices by country as one Review & Push change.
/// App Store Connect keeps them in a price schedule: manual prices (the
/// base territory's and any set by hand) and automatic ones, which follow
/// the base price with exchange rates and tax. A price set here becomes a
/// manual price, from now or from a later day, with today's until then;
/// "back to automatic" ends the territory's manual price. All of them are
/// one `POST /v1/inAppPurchasePriceSchedules`, which replaces the
/// schedule, so it carries every manual price that stays
/// (`ManualPriceSchedule`, `PriceScheduleOwner`). Restoring puts back what
/// the changed countries had.
struct InAppPurchaseCountryPrices {
    static let idPrefix = "iapPrice."
    static let path = PriceScheduleOwner.inAppPurchasePath

    let appID: StoreApp.ID
    let product: PricingProduct
    let sheet: ProductPriceSheet
    var territories = TerritoryCatalog.standard

    /// `iapPrice.<purchaseID>`: every country of one purchase in one change.
    static func changeID(productID: String) -> PendingChange.ID {
        "\(idPrefix)\(productID)"
    }

    static func owns(_ change: PendingChange) -> Bool {
        change.id.hasPrefix(idPrefix)
    }

    // MARK: - Reading a queued change

    /// The edits a queued change holds, by territory (alpha-3).
    static func edits(of change: PendingChange, territories: TerritoryCatalog = .standard) -> [String: CountryPriceEdit] {
        var edits: [String: CountryPriceEdit] = [:]
        for field in change.creation?.fields ?? [] {
            if let territoryID = PricesByCountryChanges.cancelledTerritoryID(field) { edits[territoryID] = .today }
            guard let reading = PricesByCountryChanges.reading(field) else { continue }
            if reading.isAutomatic {
                edits[reading.territoryID] = .automatic
            } else if let territory = territories.territory(alpha3: reading.territoryID),
                      let price = CurrencyFormat.forCurrency(territory.currencyCode).parse(field.newValue)
            {
                edits[reading.territoryID] = .price(price)
            }
        }
        return edits
    }

    /// The day a queued change's prices start; nil: as soon as Apple allows.
    static func startDay(of change: PendingChange) -> String? {
        change.requests.first.flatMap(PriceScheduleWrite.init)?.change.startDay
    }

    /// A queued change's prices by territory, as Prices by Country and
    /// get_prices show them: Apple's automatic price at today's equalized one.
    static func queuedPrices(of change: PendingChange, sheet: ProductPriceSheet) -> [String: QueuedCountryPrice] {
        var result: [String: QueuedCountryPrice] = [:]
        let (source, startDay) = (change.source, startDay(of: change))
        for (territoryID, edit) in edits(of: change) {
            guard let price = sheet.prices[territoryID] else { continue }
            result[territoryID] = switch edit {
            case .automatic:
                QueuedCountryPrice(price: price.equalized.customerPrice, isAutomatic: true, source: source, startDay: startDay)
            case let .price(value):
                QueuedCountryPrice(price: value, isAutomatic: false, source: source, startDay: startDay)
            case .today:
                QueuedCountryPrice(price: price.current.customerPrice, isAutomatic: false, source: source, cancelsScheduled: true)
            }
        }
        return result
    }

    // MARK: - Today's

    /// Whether an edit asks for what the territory has today, with nothing
    /// set for later, so it needn't wait.
    func isToday(_ edit: CountryPriceEdit, territoryID: String) -> Bool {
        matchesToday(edit, territoryID: territoryID) && sheet.scheduled[territoryID] == nil
    }

    private func matchesToday(_ edit: CountryPriceEdit, territoryID: String) -> Bool {
        let isManual = manualTerritoryIDs.contains(territoryID)
        switch edit {
        case .today:
            return true
        case .automatic:
            return !isManual
        case let .price(price):
            guard isManual, let current = sheet.prices[territoryID]?.current else { return false }
            return !PricingRow.differs(price, current.customerPrice)
        }
    }

    /// Territories with a manual price today: what the sheet read, else
    /// those set apart from the equalized price, and always the base.
    var manualTerritoryIDs: Set<String> {
        let read = sheet.manualTerritoryIDs ?? Set(sheet.prices.values.filter(\.isCustom).map(\.territoryID))
        return read.union([sheet.baseTerritoryID])
    }

    /// The prices set by hand from `today` on: what was read, else today's.
    /// A price whose point isn't known has an empty one.
    func schedule(today: String) -> ManualPriceSchedule {
        let prices = sheet.manualPrices ?? manualTerritoryIDs.map { territoryID in
            ManualPrice(territoryID: territoryID, pricePointID: sheet.prices[territoryID]?.current.appStoreConnectID ?? "")
        }
        return ManualPriceSchedule(baseTerritoryID: sheet.baseTerritoryID, prices: prices, today: today)
    }

    // MARK: - The change

    /// The change for these edits (by territory), or nil when there are
    /// none. They start on `startDay`, or as soon as Apple allows.
    /// `ladder` gives a territory's price points, where a chosen price's
    /// point comes from; one `queued` has already keeps its own.
    func change(
        edits: [String: CountryPriceEdit],
        startDay: String? = nil,
        queued: PendingChange? = nil,
        ladder: (String) -> PricePointLadder?,
        source: ChangeSource,
        at date: Date = .now
    ) -> PendingChange? {
        let before = schedule(today: AnalyticsDay(date).iso)
        var after = before
        let pointIDs = queued.map(Self.pointIDs) ?? [:]
        var fields: [PendingChangePart] = []
        for (territoryID, edit) in edits {
            guard let territory = territories.territory(alpha3: territoryID), let price = sheet.prices[territoryID] else { continue }
            let scheduled = sheet.scheduled[territoryID]
            let replaced = scheduled.flatMap { $0.startDay < (startDay ?? "") ? nil : $0 }
            let current = price.current.customerPrice
            // Today's price takes back what's set for later, unless it
            // comes back after that.
            if matchesToday(edit, territoryID: territoryID), edit == .today || scheduled == nil || replaced != nil {
                guard let scheduled else { continue }
                after.keepToday(in: territoryID)
                fields.append(PricesByCountryChanges.cancelField(territory: territory, scheduled: scheduled, current: current, source: source))
                continue
            }
            switch edit {
            case .today:
                continue
            case .automatic:
                guard territoryID != sheet.baseTerritoryID else { continue }
                after.useAutomatic(in: territoryID, from: startDay)
                fields.append(PricesByCountryChanges.field(
                    territory: territory, old: current, new: price.equalized.customerPrice, isAutomatic: true, source: source, replacing: replaced
                ))
            case let .price(value):
                let point = ladder(territoryID)?.point(at: value)?.appStoreConnectID
                after.set(point ?? pointIDs[territoryID]?[value] ?? "", in: territoryID, from: startDay)
                fields.append(PricesByCountryChanges.field(
                    territory: territory, old: current, new: value, isAutomatic: false, source: source, replacing: replaced
                ))
            }
        }
        guard !fields.isEmpty else { return nil }
        fields.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        return change(fields: fields, from: before, to: after, startDay: startDay, source: source, at: date)
    }

    /// Queues the change for these edits, or takes the queued one away when
    /// every country is back to today's.
    @MainActor
    func write(
        _ edits: [String: CountryPriceEdit], startDay: String?, ladder: (String) -> PricePointLadder?, source: ChangeSource, in queue: ChangeQueue,
        at date: Date = .now
    ) {
        let id = Self.changeID(productID: product.id)
        if let change = change(edits: edits, startDay: startDay, queued: queue.change(id: id), ladder: ladder, source: source, at: date) {
            queue.upsert(change)
        } else {
            queue.discard(id: id)
        }
    }

    // MARK: - Private

    private func change(
        fields: [PendingChangePart], from before: ManualPriceSchedule, to after: ManualPriceSchedule, startDay: String?, source: ChangeSource,
        at date: Date
    ) -> PendingChange {
        let owner = PriceScheduleOwner.inAppPurchase(product.id)
        let note = ManualPriceChange(from: before, to: after, startDay: startDay)
        let isComplete = Self.isComplete(after)
        let summary = PricesByCountrySummary.text(fields.compactMap(PricesByCountryChanges.summaryItem), startDay: startDay)
        var restore: [PushRequest] = []
        if Self.isComplete(before), before.hasContinuousBase, let undo = note.reversed { restore = [owner.request(before, change: undo)] }
        var change = PendingChange(
            id: Self.changeID(productID: product.id),
            appID: appID,
            section: .subscriptionPricing,
            group: String(localized: "In-App Purchase Pricing · \(product.name)", comment: "kind:title"),
            groupID: product.id,
            title: product.name,
            oldValue: "",
            newValue: summary,
            source: source,
            blockedReason: blockedReason(after, isComplete: isComplete),
            requests: isComplete ? [owner.request(after, change: note)] : [],
            restoreRequests: restore,
            createdAt: date
        )
        if startDay != nil, fields.contains(where: { PricesByCountryChanges.cancelledTerritoryID($0) == nil }) {
            change.groupNote = PriceSchedule(startDay: startDay).startNote
        }
        change.creation = PendingCreation(
            id: PricesByCountryChanges.creationID(productID: product.id),
            title: PricesByCountryChanges.rowTitle(product),
            detail: detail(summary: summary, replacing: replacedCount(before, after, fields: fields)),
            source: source,
            fields: fields
        )
        return change
    }

    private func blockedReason(_ after: ManualPriceSchedule, isComplete: Bool) -> String? {
        guard isComplete else {
            return String(localized: "Apple’s price point for this price isn’t loaded. Refresh, then set it again.", comment: "kind:error")
        }
        return after.hasContinuousBase ? nil : PriceScheduleStop.noBasePrice(territoryID: after.baseTerritoryID).errorDescription
    }

    private static func isComplete(_ schedule: ManualPriceSchedule) -> Bool {
        schedule.prices.allSatisfy { !$0.pricePointID.isEmpty }
    }

    /// The price points a queued change sets, by territory and price.
    private static func pointIDs(of change: PendingChange) -> [String: [Decimal: String]] {
        guard let note = change.requests.first.flatMap(PriceScheduleWrite.init)?.change else { return [:] }
        var result: [String: [Decimal: String]] = [:]
        for case let (territoryID, .price(value)) in edits(of: change) {
            guard let id = note.edits.first(where: { $0.territoryID == territoryID })?.after.last?.pricePointID else { continue }
            result[territoryID] = [value: id]
        }
        return result
    }

    /// Later prices the new ones take the place of.
    private func replacedCount(_ before: ManualPriceSchedule, _ after: ManualPriceSchedule, fields: [PendingChangePart]) -> Int {
        let changed = fields.compactMap { PricesByCountryChanges.reading($0)?.territoryID }
        return changed.reduce(0) { count, territoryID in
            let points = Dictionary(after.later(in: territoryID).map { ($0.startDay, $0.pricePointID) }) { $1 }
            return count + before.later(in: territoryID).count { points[$0.startDay] != $0.pricePointID }
        }
    }

    private func detail(summary: String, replacing count: Int) -> String {
        guard count > 0 else { return summary }
        let replaces = count == 1
            ? String(localized: "It replaces 1 price change scheduled in App Store Connect.", comment: "kind:label")
            : String(localized: "It replaces \(count) price changes scheduled in App Store Connect.", comment: "kind:label")
        return "\(summary) \(replaces)"
    }
}
