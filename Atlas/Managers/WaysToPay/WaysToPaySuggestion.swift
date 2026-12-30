//
//  WaysToPaySuggestion.swift
//  Atlas
//

import Foundation

/// An assistant's idea for how people could pay a subscription, shown inside
/// the card it's about until the person accepts or dismisses it.
struct WaysToPaySuggestion: Identifiable, Hashable, Codable, Sendable {
    /// A lower price from some number of seats.
    struct Step: Hashable, Codable, Sendable {
        var fromSeats: Int
        var price: Decimal
    }

    var id: String
    var productID: String
    var way: WayToPay
    /// The country its prices are in; Apple's automatic prices elsewhere.
    var territoryID: String
    /// Each month's price, for paying monthly.
    var monthlyPrice: Decimal?
    /// Only in these countries; nil is everywhere Apple allows.
    var territoryIDs: [String]?
    /// The steps, for groups.
    var steps: [Step] = []
    /// What to do, at most 8 words ("Offer it in 173 countries").
    var title: String
    /// The strongest evidence, one sentence, at most 110 characters.
    var why: String
    var layers: SuggestionLayers?
    /// Who suggested it, e.g. "Claude Code".
    var source: String
    var receivedAt: Date

    /// "Also €3.99 a month in Germany, and Apple’s automatic prices
    /// elsewhere", "$35.99 a seat from 2, $31.99 from 10".
    var valueText: String {
        let currency = WaysToPayText.currency(territoryID)
        let place = WaysToPayText.sentencePlace(territoryID)
        switch way {
        case .monthly:
            let amount = currency.format(monthlyPrice ?? 0)
            guard let territoryIDs else {
                return String(localized: "Also \(amount) a month in \(place), and Apple’s automatic prices elsewhere", comment: "kind:value")
            }
            return String(
                localized: "Also \(amount) a month in \(place), in \(WaysToPayText.countries(territoryIDs.count))",
                comment: "kind:value · the last value reads “173 countries”"
            )
        case .groups:
            return Self.list(steps, currency: currency, place: place)
        }
    }

    /// What people have today, in the country the suggestion is about.
    func nowText(_ ways: WaysToPay?) -> String {
        let currency = WaysToPayText.currency(territoryID)
        let place = WaysToPayText.sentencePlace(territoryID)
        switch way {
        case .monthly:
            guard let plan = ways?.monthly.value, plan.isOffered, let price = plan.prices[territoryID]?.price else {
                return String(localized: "Only all at once", comment: "kind:value")
            }
            return String(
                localized: "\(currency.format(price)) a month in \(place), in \(WaysToPayText.countries(plan.territoryIDs.count))",
                comment: "kind:value · the last value reads “173 countries”"
            )
        case .groups:
            guard let steps = ways?.prices[territoryID]?.steps, !steps.isEmpty else {
                return String(localized: "Every seat costs the same", comment: "kind:label")
            }
            return Self.list(steps.map { Step(fromSeats: $0.fromSeats, price: $0.price) }, currency: currency, place: place)
        }
    }

    private static func list(_ steps: [Step], currency: CurrencyFormat, place: String) -> String {
        let list = steps.map { step in
            String(localized: "\(currency.format(step.price)) from \(step.fromSeats) seats", comment: "kind:value · a group price")
        }
        return String(localized: "\(list.joined(separator: ", ")) in \(place)", comment: "kind:value")
    }
}
