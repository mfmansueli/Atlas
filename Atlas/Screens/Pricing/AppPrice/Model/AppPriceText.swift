//
//  AppPriceText.swift
//  Atlas
//

import Foundation

/// How the app's price reads in Pricing, Review & Push and the MCP tools.
enum AppPriceText {
    /// "Free" for 0, else the amount in the currency: "$2.99", "R$ 14,90".
    static func price(_ amount: Decimal, currencyCode: String) -> String {
        amount == 0 ? String(localized: "Free") : CurrencyFormat.forCurrency(currencyCode).format(amount)
    }

    /// "$2.99 in the United States".
    static func price(_ amount: Decimal, in territory: AppTerritory) -> String {
        let price = price(amount, currencyCode: territory.currencyCode)
        return amount == 0 ? price : String(localized: "\(price) in \(territory.name)")
    }

    /// What the change sets: "Free everywhere" or "$2.99 in the United
    /// States · equalized everywhere else", and its day: "… · from Feb 1,
    /// 2027". Countries `keeping` a price set by hand aren't equalized.
    static func newPrice(_ amount: Decimal, in territory: AppTerritory, from startDay: String? = nil, keeping kept: Int = 0) -> String {
        let text = switch (amount == 0, kept > 0) {
        case (true, false): String(localized: "Free everywhere")
        case (true, true): String(localized: "Free in \(territory.name)", comment: "kind:value")
        case (false, false): String(localized: "\(price(amount, in: territory)) · equalized everywhere else")
        case (false, true): price(amount, in: territory)
        }
        guard let day = PriceSchedule(startDay: startDay).startDate else { return text }
        return String(localized: "\(text) · from \(PricingText.date(day))", comment: "kind:value")
    }

    /// Countries and regions a new base price leaves as they are.
    static func kept(_ count: Int) -> String {
        count == 1
            ? String(localized: "1 other country or region keeps the price set by hand there.", comment: "kind:hint")
            : String(localized: "\(count) other countries or regions keep the price set by hand there.", comment: "kind:hint")
    }

    /// Countries and regions with a price of their own.
    static func setByHand(in count: Int) -> String {
        count == 1
            ? String(localized: "Set by hand in 1 other country or region.", comment: "kind:description")
            : String(localized: "Set by hand in \(count) other countries or regions.", comment: "kind:description")
    }

    /// "Proceeds $2.54", Apple's own figure for the point.
    static func proceeds(_ amount: Decimal, currencyCode: String) -> String {
        String(localized: "Proceeds \(CurrencyFormat.forCurrency(currencyCode).format(amount))")
    }
}
