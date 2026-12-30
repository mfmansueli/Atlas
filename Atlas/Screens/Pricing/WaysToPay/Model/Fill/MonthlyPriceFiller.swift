//
//  MonthlyPriceFiller.swift
//  Atlas
//

import Foundation

/// Every country's monthly price from the one set in one of them. Apple's
/// answer counts where 12 payments of it fit the country's yearly price;
/// elsewhere it's the same share of that price, on Apple's points.
struct MonthlyPriceFiller {
    var territoryID: String
    var price: Decimal
    /// Today's yearly prices, by country.
    var yearly: [String: Decimal]
    var equalized: [String: WaysToPayPoint]

    /// Countries Apple's answer doesn't fit, whose points have to be read.
    func missing(in territoryIDs: Set<String>) -> [String] {
        territoryIDs.filter { $0 != territoryID && fitting($0) == nil && yearly[$0] != nil }.sorted()
    }

    /// The prices of `territoryIDs`; a country where nothing fits is left
    /// out, since Apple would refuse it.
    func prices(in territoryIDs: Set<String>, ladders: [String: PricePointLadder]) -> [String: WaysToPayPoint] {
        territoryIDs.reduce(into: [:]) { result, id in
            result[id] = fitting(id) ?? relative(id, ladder: ladders[id])
        }
    }

    private func fitting(_ id: String) -> WaysToPayPoint? {
        guard let point = equalized[id], let year = yearly[id], MonthlyPlanRule.allows(point.price, yearly: year) else { return nil }
        return point
    }

    private func relative(_ id: String, ladder: PricePointLadder?) -> WaysToPayPoint? {
        guard let ladder, let year = yearly[id], let base = yearly[territoryID], base > 0 else { return nil }
        let allowed = PricePointLadder(territoryID: id, currencyCode: ladder.currencyCode, points: MonthlyPlanRule.points(in: ladder, yearly: year))
        return allowed.nearest(to: year * price / base, rounding: .auto).flatMap(WaysToPayPoint.init)
    }
}
