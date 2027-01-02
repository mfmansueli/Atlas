//
//  PriceChangeFactory.swift
//  Atlas
//

import Foundation

/// Builds the pending change for one territory's new price: the review
/// row's text, the `POST /v1/subscriptionPrices` that sets it (on the
/// subscription's schedule), the request that puts the old price back, and
/// the check that today's price hasn't changed in App Store Connect since
/// it was read. A price scheduled there gives its place to the new one, or
/// goes without one (`cancellation`).
struct PriceChangeFactory {
    let appID: StoreApp.ID
    let product: PricingProduct
    /// When the change takes effect; restores always apply at once.
    var schedule = PriceSchedule.immediate
    /// The prices App Store Connect has for later days, by territory.
    var scheduled: [String: ScheduledPrice] = [:]
    /// Steps for groups, which go with a new price, by territory.
    var groupPrices: [String: CountryGroupPrices] = [:]
    /// Today's monthly payment, by territory.
    var monthlyPlan: [String: PricePoint] = [:]

    init(appID: StoreApp.ID, product: PricingProduct, schedule: PriceSchedule = .immediate) {
        self.appID = appID
        self.product = product
        self.schedule = schedule
    }

    /// With what `sheet` read about the product's later prices and its
    /// other ways to pay.
    init(appID: StoreApp.ID, product: PricingProduct, schedule: PriceSchedule = .immediate, sheet: ProductPriceSheet) {
        self.init(appID: appID, product: product, schedule: schedule)
        scheduled = sheet.scheduled
        groupPrices = sheet.groupPrices
        monthlyPlan = sheet.monthlyPlan
    }

    /// One pending change per subscription and territory, so a new price replaces the queued one.
    static func changeID(productID: String, territoryID: String) -> PendingChange.ID {
        "price.\(productID).\(territoryID)"
    }

    var group: String { String(localized: "Subscription Pricing · \(product.name)") }

    func change(for territory: Territory, from old: PricePoint, to new: PricePoint, source: ChangeSource, at date: Date = .now) -> PendingChange {
        let currency = CurrencyFormat.forCurrency(territory.currencyCode)
        // A price and its steps for groups are one to Apple: the new price
        // takes today's along, and so does the one that puts it back.
        let steps = groupPrices[territory.id]?.steps ?? []
        let goesUp = new.customerPrice > old.customerPrice
        let push = new.appStoreConnectID.map { pointID in
            schedule.request(
                subscriptionID: product.id, territoryID: territory.id, pricePointID: pointID, replacing: scheduled[territory.id]?.resource,
                steps: steps, goesUp: goesUp
            ).request
        }
        let restore = old.appStoreConnectID.map { pointID in
            PriceSchedule.immediate.request(
                subscriptionID: product.id, territoryID: territory.id, pricePointID: pointID, steps: steps, goesUp: !goesUp
            ).request
        }
        var change = PendingChange(
            id: Self.changeID(productID: product.id, territoryID: territory.id),
            appID: appID,
            section: .subscriptionPricing,
            group: group,
            groupID: product.id,
            title: territory.name,
            flagRegion: territory.alpha2,
            oldValue: currency.format(old.customerPrice),
            newValue: currency.format(new.customerPrice),
            deltaPercent: PriceChange(old: old.customerPrice, new: new.customerPrice).percent,
            source: source,
            blockedReason: blockedReason(territory: territory, price: new.customerPrice, hasPoint: push != nil),
            requests: push.map { [$0] } ?? [],
            restoreRequests: restore.map { [$0] } ?? [],
            conflictCheck: conflictCheck(territory: territory, expected: old.customerPrice),
            createdAt: date
        )
        change.groupNote = schedule.note(for: [change])
        return change
    }

    /// Takes the territory's scheduled price away, so today's stays. Undo
    /// schedules it again.
    func cancellation(
        of scheduled: ScheduledPrice, in territory: Territory, keeping current: PricePoint, source: ChangeSource, at date: Date = .now
    ) -> PendingChange {
        let currency = CurrencyFormat.forCurrency(territory.currencyCode)
        return PendingChange(
            id: Self.changeID(productID: product.id, territoryID: territory.id),
            appID: appID,
            section: .subscriptionPricing,
            group: group,
            groupID: product.id,
            title: territory.name,
            flagRegion: territory.alpha2,
            oldValue: currency.format(scheduled.customerPrice),
            newValue: currency.format(current.customerPrice),
            source: source,
            blockedReason: groupPrices[territory.id]?.stop(at: current.customerPrice, place: territory.name, currency: currency),
            requests: scheduled.resource.map { [ScheduledPriceRemoval(price: $0).request] } ?? [],
            restoreRequests: scheduled.resource.map { [$0.create(startsSoonestOncePassed: true).request] } ?? [],
            conflictCheck: conflictCheck(territory: territory, expected: current.customerPrice),
            createdAt: date
        )
    }

    private func blockedReason(territory: Territory, price: Decimal, hasPoint: Bool) -> String? {
        let stop = CountryPriceStop.text(
            at: price, place: territory.name, currency: CurrencyFormat.forCurrency(territory.currencyCode),
            groups: groupPrices[territory.id], monthly: monthlyPlan[territory.id]?.customerPrice
        )
        if let stop { return stop }
        return hasPoint ? nil : String(localized: "Apple’s price point for this price isn’t loaded. Refresh, then set it again.")
    }

    /// Reads the territory's price right before pushing; a different price
    /// there means someone changed it in App Store Connect meanwhile.
    private func conflictCheck(territory: Territory, expected: Decimal) -> ConflictCheck {
        ConflictCheck(
            path: SubscriptionPriceCheck(subscriptionID: product.id, territoryID: territory.id).path,
            keyPath: ["included", "0", "attributes", "customerPrice"],
            expected: NSDecimalNumber(decimal: expected).stringValue,
            format: .currency(code: territory.currencyCode, localeIdentifier: territory.localeIdentifier)
        )
    }
}
