//
//  PriceChangeFactory+Country.swift
//  Atlas
//

import Foundation

extension PriceChangeFactory {
    /// One country's new price, as Prices by Country and propose_prices
    /// queue it: under the product's one row. Today's price is no change,
    /// unless another one is scheduled there: then that one goes. Nil when
    /// there's nothing to change.
    func countryChange(for territory: Territory, to point: PricePoint, in sheet: ProductPriceSheet, source: ChangeSource) -> PendingChange? {
        guard let price = sheet.prices[territory.id] else { return nil }
        let planned = sheet.scheduled[territory.id]
        let current = price.current.customerPrice
        guard PricingRow.differs(point.customerPrice, current) else {
            guard let planned else { return nil }
            return PricesByCountryChanges.decorated(
                cancellation(of: planned, in: territory, keeping: price.current, source: source),
                product: product,
                field: PricesByCountryChanges.cancelField(territory: territory, scheduled: planned, current: current, source: source)
            )
        }
        let isBase = territory.id == sheet.baseTerritoryID
        return PricesByCountryChanges.decorated(
            change(for: territory, from: price.current, to: point, source: source),
            product: product,
            territory: territory,
            old: current,
            new: point.customerPrice,
            isAutomatic: !isBase && !PricingRow.differs(point.customerPrice, price.equalized.customerPrice),
            replacing: planned
        )
    }
}
