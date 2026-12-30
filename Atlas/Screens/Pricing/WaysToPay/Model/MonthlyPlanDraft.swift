//
//  MonthlyPlanDraft.swift
//  Atlas
//

import Foundation

/// "Pay monthly, stay 12 months" as the person sets it.
struct MonthlyPlanDraft: Codable, Hashable, Sendable {
    /// The country the price is set in; Apple works out the others from it.
    var territoryID: String
    /// Where new people can choose it, the price of a month in each.
    var prices: [String: WaysToPayPoint]
    /// Countries whose price the person set apart.
    var setByHand: Set<String> = []
    /// Everywhere Apple allows, not only in chosen countries.
    var isEverywhere = true
    /// The day new prices start; nil is right away.
    var startDay: String?

    var price: Decimal? { prices[territoryID]?.price }
}
