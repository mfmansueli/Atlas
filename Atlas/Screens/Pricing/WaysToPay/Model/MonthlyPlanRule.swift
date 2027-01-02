//
//  MonthlyPlanRule.swift
//  Atlas
//

import Foundation

/// Apple's rules for a year paid monthly: 12 payments add up to at least the
/// yearly price and at most 1.5 times it, and two countries don't have it.
enum MonthlyPlanRule {
    /// The United States and Singapore, by Apple's App Store Connect Help.
    static let notOffered: Set<String> = ["USA", "SGP"]
    static let payments = 12
    private static let highest = Decimal(15) / 10
    /// "1.5", for the sentences that say the rule.
    static var highestText: String { highest.text(1) }

    /// The 12 payments of `price` a month.
    static func total(_ price: Decimal) -> Decimal {
        price * Decimal(payments)
    }

    static func allows(_ price: Decimal, yearly: Decimal) -> Bool {
        total(price) >= yearly && total(price) <= yearly * highest
    }

    /// Apple's points inside the rule, lowest first.
    static func points(in ladder: PricePointLadder, yearly: Decimal) -> [PricePoint] {
        ladder.points.filter { allows($0.customerPrice, yearly: yearly) }
    }

    /// The monthly price a yearly one starts with: a tenth of it, so a year
    /// paid monthly costs 20% more, on one of Apple's points.
    static func start(yearly: Decimal, in ladder: PricePointLadder) -> PricePoint? {
        let allowed = PricePointLadder(territoryID: ladder.territoryID, currencyCode: ladder.currencyCode, points: points(in: ladder, yearly: yearly))
        return allowed.nearest(to: yearly / 10, rounding: .auto)
    }

    /// Why a price doesn't fit, in one sentence; nil when it does.
    static func problem(_ price: Decimal, yearly: Decimal, currency: CurrencyFormat) -> String? {
        guard !allows(price, yearly: yearly) else { return nil }
        let sum = currency.format(total(price))
        let year = currency.format(yearly)
        return total(price) < yearly
            ? String(localized: "12 payments come to \(sum), less than the \(year) for a year. Set a higher price.", comment: "kind:error")
            : String(localized: "12 payments come to \(sum), over \(highestText) times the \(year) for a year. Set a lower price.", comment: "kind:error")
    }
}
