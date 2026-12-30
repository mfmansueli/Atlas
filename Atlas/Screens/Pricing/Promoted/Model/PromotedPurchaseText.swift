//
//  PromotedPurchaseText.swift
//  Atlas
//

import Foundation

/// A purchase's words on the Promoted page: what it is and its price.
enum PromotedPurchaseText {
    /// "Everything, for a year · $39.99", or "1 year · $39.99" when the
    /// App Store has no description of it.
    static func line(_ product: PricingProduct?, detail: String?, price: String?) -> String {
        let what = detail.flatMap { $0.isEmpty ? nil : $0 } ?? product?.durationText
        return [what, price].compactMap(\.self).joined(separator: " · ")
    }

    /// "Subscription · $39.99 a year", "One-time purchase · $59.99".
    static func kindLine(_ product: PricingProduct, price: String?) -> String {
        guard product.isInAppPurchase else {
            let title = String(localized: "Subscription", comment: "kind:label · a purchase to promote")
            guard let price else { return title }
            return "\(title) · \(price)\(per(product.period))"
        }
        let title = product.isConsumable
            ? String(localized: "Consumable · not shown in search", comment: "kind:label · a purchase to promote")
            : String(localized: "One-time purchase", comment: "kind:label · a purchase to promote")
        return [title, price].compactMap(\.self).joined(separator: " · ")
    }

    private static func per(_ period: SubscriptionPeriod?) -> String {
        switch period {
        case .oneWeek: " " + String(localized: "a week", comment: "kind:label · after a price: $1.99 a week")
        case .oneMonth: " " + String(localized: "a month", comment: "kind:label · after a price: $4.99 a month")
        case .twoMonths: " " + String(localized: "every 2 months", comment: "kind:label · after a price")
        case .threeMonths: " " + String(localized: "every 3 months", comment: "kind:label · after a price")
        case .sixMonths: " " + String(localized: "every 6 months", comment: "kind:label · after a price")
        case .oneYear: " " + String(localized: "a year", comment: "kind:label · after a price: $39.99 a year")
        case nil: ""
        }
    }

    /// "1st", "2nd", in the person's language.
    static func ordinal(_ position: Int, locale: Locale = .current) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .ordinal
        return formatter.string(from: position as NSNumber) ?? String(position)
    }
}
