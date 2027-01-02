//
//  PriceSchedule+Changes.swift
//  Atlas
//

import Foundation

/// Reading a schedule back from queued price changes, and writing one into
/// them.
extension PriceSchedule {
    /// The schedule a queued price change was written with, or nil when its
    /// first request isn't a `POST /v1/subscriptionPrices` Atlas built (it
    /// only takes a scheduled price away).
    init?(change: PendingChange) {
        guard let price = change.requests.first.flatMap(SubscriptionPriceCreateRequest.init) else { return nil }
        self.init(startDay: price.startDay, preservesCurrentPrice: price.atlas?.schedulePreserves ?? price.data.attributes.preserveCurrentPrice)
    }

    /// The schedule of a product's queued price changes: the first one that
    /// has a readable request, else immediate. An in-app purchase's are one
    /// change with one day.
    @MainActor
    static func current(in queue: ChangeQueue, appID: StoreApp.ID, productID: String) -> PriceSchedule {
        if let purchase = queue.change(id: InAppPurchaseCountryPrices.changeID(productID: productID)) {
            return PriceSchedule(startDay: InAppPurchaseCountryPrices.startDay(of: purchase))
        }
        let prefix = PriceChangeFactory.changeID(productID: productID, territoryID: "")
        return queue.changes(for: appID, section: .subscriptionPricing)
            .lazy
            .filter { $0.id.hasPrefix(prefix) }
            .compactMap(PriceSchedule.init(change:))
            .first ?? .immediate
    }

    /// Writes this schedule into every queued price change of one
    /// subscription, as the schedule sheet's Save does; returns how many
    /// changes it rewrote.
    @MainActor
    @discardableResult
    func apply(in queue: ChangeQueue, appID: StoreApp.ID, productID: String) -> Int {
        let prefix = PriceChangeFactory.changeID(productID: productID, territoryID: "")
        let rewritten = queue.changes(for: appID, section: .subscriptionPricing)
            .filter { $0.id.hasPrefix(prefix) }
            .map(applied(to:))
        queue.upsert(contentsOf: rewritten)
        return rewritten.count
    }

    /// The change with this schedule: its price writes (and an assistant's
    /// alternative's) carry the start day and the subscriber choice, and the
    /// review group's note says so. Restore writes stay immediate, and so
    /// does a scheduled price taken away.
    func applied(to change: PendingChange) -> PendingChange {
        var change = change
        guard PriceSchedule(change: change) != nil else { return change }
        change.requests = change.requests.map(applied)
        change.groupNote = note(for: [change])
        if var alternative = change.alternative {
            alternative.requests = alternative.requests.map(applied)
            change.alternative = alternative
        }
        return change
    }

    /// The request body for these attributes, as `PriceChangeFactory` builds
    /// it. `replaced` is the price the territory has scheduled, if any, and
    /// `steps` its prices for groups. With steps, Apple keeps people's price
    /// only when the new one `goesUp`.
    func request(
        subscriptionID: String, territoryID: String, pricePointID: String, replacing replaced: ScheduledSubscriptionPrice? = nil,
        steps: [GroupPriceStep] = [], goesUp: Bool = true
    ) -> SubscriptionPriceCreateRequest {
        let reachesEveryone = !steps.isEmpty && !goesUp
        var note = replaced.map { SubscriptionPriceCreateRequest.PushNote(replaces: $0) }
        if reachesEveryone {
            note = note ?? .init()
            note?.schedulePreserves = preservesCurrentPrice
        }
        return SubscriptionPriceCreateRequest(
            subscriptionID: subscriptionID,
            territoryID: territoryID,
            pricePointID: pricePointID,
            preserveCurrentPrice: preservesCurrentPrice && !reachesEveryone,
            startDate: startDay,
            steps: steps,
            note: note
        )
    }

    // MARK: - Private

    private func applied(_ request: PushRequest) -> PushRequest {
        guard var price = SubscriptionPriceCreateRequest(request) else { return request }
        if price.atlas?.schedulePreserves == nil {
            price.data.attributes.preserveCurrentPrice = preservesCurrentPrice
        } else {
            price.atlas?.schedulePreserves = preservesCurrentPrice
        }
        price.data.attributes.startDate = startDay
        return price.request
    }
}
