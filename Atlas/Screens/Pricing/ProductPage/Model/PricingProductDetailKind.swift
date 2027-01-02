//
//  PricingProductDetailKind.swift
//  Atlas
//

import Foundation

/// Which fact a Details row of a product's page shows (`PricingProductDetails`).
enum PricingProductDetailKind: String, Sendable {
    case type
    case productID
    case group
    /// Its level in the group, which Change Levels… moves.
    case level
    case basePrice
    case availability
    /// The plan paid monthly over 12 months, set in App Store Connect.
    case monthlyPlan
    case familySharing
    case commission
    case exchangeRates
    case taxCategory
}
