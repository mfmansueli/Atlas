//
//  PricingProductTab.swift
//  Atlas
//

import Foundation

/// The tabs of a product's page in Pricing (boards 73 and 112): Prices by
/// Country · Ways to Pay · Results · Offers · Review Screenshot · Details.
enum PricingProductTab: String, CaseIterable, Identifiable, Hashable, Sendable {
    case pricesByCountry
    case waysToPay
    case results
    case offers
    case reviewScreenshot
    case details

    var id: String { rawValue }

    /// A one-time purchase has no other way to pay.
    static func tabs(for product: PricingProduct) -> [PricingProductTab] {
        allCases.filter { $0 != .waysToPay || !product.isInAppPurchase }
    }

    var title: String {
        switch self {
        case .pricesByCountry: String(localized: "Prices by Country", comment: "kind:segment")
        case .waysToPay: String(localized: "Ways to Pay", comment: "kind:segment")
        case .results: String(localized: "Results", comment: "kind:segment")
        case .offers: String(localized: "Offers", comment: "kind:segment")
        case .reviewScreenshot: String(localized: "Review Screenshot", comment: "kind:segment")
        case .details: String(localized: "Details", comment: "kind:segment")
        }
    }
}
