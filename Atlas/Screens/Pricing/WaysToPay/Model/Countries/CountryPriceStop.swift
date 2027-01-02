//
//  CountryPriceStop.swift
//  Atlas
//

import Foundation

/// Why a country's price for one seat, paid all at once, can't be set in
/// Prices by Country: it would break a way to pay that follows from it.
enum CountryPriceStop {
    /// One sentence that says where to change both; nil when nothing stops
    /// it. `monthly` is what people pay each month there.
    static func text(
        at price: Decimal, place: String, currency: CurrencyFormat, groups: CountryGroupPrices?, monthly: Decimal?
    ) -> String? {
        if let stop = groups?.stop(at: price, place: place, currency: currency) { return stop }
        guard let monthly, !MonthlyPlanRule.allows(monthly, yearly: price) else { return nil }
        let total = currency.format(MonthlyPlanRule.total(monthly))
        return MonthlyPlanRule.total(monthly) < price
            ? String(
                localized: "12 monthly payments in \(place) come to \(total), less than this price. Raise them first in Ways to Pay.",
                comment: "kind:error"
            )
            : String(
                localized: """
                12 monthly payments in \(place) come to \(total), over \(MonthlyPlanRule.highestText) times this price. \
                Lower them first in Ways to Pay.
                """,
                comment: "kind:error"
            )
    }
}
