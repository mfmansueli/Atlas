//
//  ProductPriceSheet.swift
//  Atlas
//

import Foundation

/// Everything the matrix needs about one product's prices: today's price
/// and the equalized price per territory, Apple's price point ladders, and
/// the sales evidence behind suggestions.
struct ProductPriceSheet: Sendable {
    var productID: String
    var baseTerritoryID: String
    var basePrice: Decimal
    var prices: [String: TerritoryPrice]
    /// Ladders by territory. Until Apple's real ladder arrives, a territory has
    /// one simulated from its equalization multiplier, without point IDs.
    var ladders: [String: PricePointLadder]
    /// Territories whose ladder is Apple's own, so their points can be pushed.
    var exactLadderIDs: Set<String>
    var sales: PricingSalesData
    /// An in-app purchase's territories with a price set by hand today (its
    /// base territory and any other); the rest follow Apple's automatic
    /// price. Nil when unknown: subscriptions, which have no automatic
    /// prices, and sheets made without it.
    var manualTerritoryIDs: Set<String>?
    /// An in-app purchase's prices set by hand from today on, later ones
    /// too: a new price schedule sends them all again, so no country loses
    /// its price. Nil when they weren't read.
    var manualPrices: [ManualPrice]?
    /// A price that starts later, by territory: today's stays until its
    /// day. Apple has room for one per territory in a subscription; an
    /// in-app purchase's soonest is here.
    var scheduled: [String: ScheduledPrice] = [:]
    /// Today's monthly payment by territory, where people can also pay for
    /// a year monthly. Ways to Pay changes it.
    var monthlyPlan: [String: PricePoint] = [:]
    /// Territories where several seats cost less each, with their steps: a
    /// new price takes them along.
    var groupPrices: [String: CountryGroupPrices] = [:]

    init(
        productID: String,
        baseTerritoryID: String,
        basePrice: Decimal,
        prices: [String: TerritoryPrice],
        ladders: [String: PricePointLadder] = [:],
        exactLadderIDs: Set<String> = [],
        sales: PricingSalesData = .notRead
    ) {
        self.productID = productID
        self.baseTerritoryID = baseTerritoryID
        self.basePrice = basePrice
        self.prices = prices
        self.ladders = ladders
        self.exactLadderIDs = exactLadderIDs
        self.sales = sales
    }

    func ladder(for territory: Territory, commission: Commission) -> PricePointLadder {
        if let ladder = ladders[territory.id] { return ladder }
        let multiplier = prices[territory.id]?.equalizationMultiplier ?? 1
        return SimulatedPriceLadder.make(territory: territory, equalizationMultiplier: multiplier, commission: commission)
    }

    /// Whether the territory's price points are Apple's own, fetched for this
    /// product, not simulated. No suggestion is shown on a simulated grid.
    func hasRealGrid(_ territoryID: String) -> Bool {
        exactLadderIDs.contains(territoryID)
    }

    /// Territories that still need Apple's ladder before a price there can be pushed.
    func missingLadders(in territoryIDs: some Sequence<String>) -> [String] {
        territoryIDs.filter { !exactLadderIDs.contains($0) && prices[$0] != nil }
    }

    /// Why `price` can't be set in the territory: it would break another
    /// way to pay there. Nil when nothing stops it.
    func stop(at price: Decimal, in territory: Territory) -> String? {
        CountryPriceStop.text(
            at: price, place: territory.name, currency: CurrencyFormat.forCurrency(territory.currencyCode),
            groups: groupPrices[territory.id], monthly: monthlyPlan[territory.id]?.customerPrice
        )
    }

    /// The base price on its way: `queued` in Review & Push, else the one
    /// App Store Connect has scheduled. Nil when today's stays.
    func nextBasePrice(queued: QueuedPrice?) -> Decimal? {
        queued?.price ?? scheduled[baseTerritoryID]?.customerPrice
    }

    /// Adds Apple's ladders as they arrive.
    mutating func merge(_ newLadders: [String: PricePointLadder]) {
        for (territoryID, ladder) in newLadders where !ladder.isEmpty {
            ladders[territoryID] = ladder
            exactLadderIDs.insert(territoryID)
            // The current and equalized points now carry Apple's IDs too.
            if var price = prices[territoryID] {
                price.current = ladder.point(at: price.current.customerPrice) ?? price.current
                price.equalized = ladder.point(at: price.equalized.customerPrice) ?? price.equalized
                prices[territoryID] = price
            }
        }
    }
}
