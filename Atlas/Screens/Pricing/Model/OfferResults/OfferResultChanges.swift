//
//  OfferResultChanges.swift
//  Atlas
//

import Foundation

/// Which changes Pricing → Results reads trials and paid starts for
/// (board 101): every pushed introductory offer (created, replaced, ended,
/// deleted), other subscription offer and subscription price push of the
/// last `lookbackDays`, newest first, then what waits in Review & Push.
/// In-app purchase prices aren't: Sales and Trends' subscription reports
/// don't count them.
enum OfferResultChanges {
    /// Older changes than this are past what Analytics keeps.
    static let lookbackDays = 180

    static func make(
        appID: StoreApp.ID,
        catalog: PricingCatalog,
        records: [PushRecord],
        queued: [PendingChange],
        today: Date,
        territories: TerritoryCatalog = .standard
    ) -> [OfferResultChange] {
        let oldest = today.addingTimeInterval(-Double(lookbackDays) * 86400)
        var pushed: [OfferResultChange] = []
        for record in records where record.appID == appID && record.date >= oldest {
            pushed += changes(in: record.pushed, catalog: catalog, appID: appID, territories: territories) { change in
                live(of: change, pushedOn: record.date)
            }.map { change in
                var change = change
                // Two pushes of the same change are two rows.
                change.id += "@\(record.id.uuidString)"
                return change
            }
        }
        pushed.sort { ($0.live ?? .distantPast) > ($1.live ?? .distantPast) }
        let waiting = changes(in: queued.filter(\.hasResults), catalog: catalog, appID: appID, territories: territories) { _ in nil }
        return pushed + waiting
    }

    /// The measured changes among `changes`: each offer on its own, a
    /// product's prices together. `live` says when each went live (nil:
    /// still queued) and whether it was set for that day.
    private static func changes(
        in changes: [PendingChange],
        catalog: PricingCatalog,
        appID: StoreApp.ID,
        territories: TerritoryCatalog,
        live: (PendingChange) -> (date: Date, scheduled: Bool)?
    ) -> [OfferResultChange] {
        var result: [OfferResultChange] = []
        for change in changes where change.isMeasuredOffer {
            result.append(offer(change, catalog: catalog, appID: appID, live: live(change)))
        }
        let prices = changes.filter { $0.isPriceChange && $0.id.hasPrefix("price.") }
        for product in catalog.products where !product.isInAppPurchase {
            let prefix = PriceChangeFactory.changeID(productID: product.id, territoryID: "")
            let mine = prices.filter { $0.id.hasPrefix(prefix) }
            guard let first = mine.first else { continue }
            let changed = mine.compactMap { territories.territory(alpha3: String($0.id.dropFirst(prefix.count))) }
            let when = live(first)
            result.append(OfferResultChange(
                id: "price.\(product.id)", kind: .price, title: priceTitle(product: product, changes: mine, territories: changed),
                product: product, territories: changed, live: when?.date, isScheduled: when?.scheduled ?? false,
                pushed: when == nil ? [] : mine
            ))
        }
        return result
    }

    private static func offer(
        _ change: PendingChange, catalog: PricingCatalog, appID: StoreApp.ID, live: (date: Date, scheduled: Bool)?
    ) -> OfferResultChange {
        let product = product(of: change, catalog: catalog, appID: appID)
        let name = product?.name
        var result = OfferResultChange(
            id: change.id, kind: .otherOffer, title: name.map { "\($0): \(change.title)" } ?? change.title, product: product,
            live: live?.date, isScheduled: live?.scheduled ?? false, pushed: live == nil ? [] : [change]
        )
        guard IntroductoryOfferChangeBuilder.owns(change) else { return result }
        result.kind = .introductoryOffer
        result.hadOfferBefore = IntroductoryOfferChangeBuilder.removal(in: change) != nil
        result.hasOfferAfter = IntroductoryOfferChangeBuilder.offer(in: change) != nil
        let terms = result.hadOfferBefore ? "\(change.oldValue) → \(change.newValue)" : change.newValue
        result.title = name.map { "\($0): \(terms)" } ?? terms
        return result
    }

    /// When a pushed change went live: an introductory offer's start day,
    /// the day after an offer's last day, else when it was pushed.
    static func live(of change: PendingChange, pushedOn date: Date) -> (date: Date, scheduled: Bool) {
        if let start = IntroductoryOfferChangeBuilder.offer(in: change)?.startDate, start > date {
            return (start, true)
        }
        if case let .end(day)? = IntroductoryOfferChangeBuilder.removal(in: change)?.action {
            return (day.addingTimeInterval(86400), true)
        }
        return (date, false)
    }

    /// The subscription an offer change is on: its ID holds the product ID
    /// (`introductoryOffer.<app>.<productID>`, `promotionalOffer.<app>.<productID>.<offer>`).
    static func product(of change: PendingChange, catalog: PricingCatalog, appID: StoreApp.ID) -> PricingProduct? {
        let matches = catalog.products.filter { product in
            guard !product.isInAppPurchase else { return false }
            return PendingChange.measuredOfferPrefixes.contains { prefix in
                let base = "\(prefix)\(appID).\(product.productID)"
                return change.id == base || change.id.hasPrefix(base + ".")
            }
        }
        return matches.max { $0.productID.count < $1.productID.count }
    }

    /// "Lumen Plus Annual: $39.99 → $34.99 in United States", or
    /// "Lumen Plus Annual: prices in 12 countries".
    private static func priceTitle(product: PricingProduct, changes: [PendingChange], territories: [Territory]) -> String {
        if changes.count == 1, let change = changes.first, let territory = territories.first {
            return String(
                localized: "\(product.name): \(change.oldValue) → \(change.newValue) in \(territory.name)",
                comment: "kind:title · one country's price change in Results"
            )
        }
        return String(localized: "\(product.name): prices in \(changes.count) countries", comment: "kind:title · a price push in Results")
    }
}
