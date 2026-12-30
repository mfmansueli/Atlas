//
//  SampleLedger+Prices.swift
//  Atlas
//

import Foundation

/// The prices pushed in the sample, laid over Lumen's.
extension SampleLedger {
    /// `sheet` with every price pushed for its product.
    func applying(to sheet: ProductPriceSheet, commission: Commission) -> ProductPriceSheet {
        var sheet = sheet
        let prefix = "price.\(sheet.productID)."
        for change in pushed(prefix) {
            let territoryID = String(change.id.dropFirst(prefix.count))
            guard let territory = TerritoryCatalog.standard.territory(alpha3: territoryID) else { continue }
            let currency = CurrencyFormat.forCurrency(territory.currencyCode)
            let points = sheet.ladder(for: territory, commission: commission).points
            guard let point = points.first(where: { currency.format($0.customerPrice) == change.newValue }) else { continue }
            sheet.prices[territoryID]?.current = point
            if territoryID == sheet.baseTerritoryID { sheet.basePrice = point.customerPrice }
        }
        return sheet
    }
}
