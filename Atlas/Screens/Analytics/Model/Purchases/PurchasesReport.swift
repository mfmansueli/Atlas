//
//  PurchasesReport.swift
//  Atlas
//

import Foundation

/// What Apple's App Store Purchases report says people paid once for: the
/// app itself and in-app purchases that aren't subscriptions. Subscriptions
/// are in the same report as "In-app purchases"; Proceeds already counts
/// them from Sales and Trends, so they stay out.
/// https://developer.apple.com/documentation/analytics-reports/app-store-purchase
struct PurchasesReport: Hashable, Sendable {
    /// One product's or source's part.
    struct Row: Hashable, Sendable, Identifiable {
        var id: String
        var name: String
        /// Less refunds, which Apple counts as negative purchases.
        var purchases: Int
        var proceeds: Decimal
    }

    var period: AnalyticsPeriod
    /// The most money first.
    var products: [Row]
    /// Where the buyers found the app, the most money first.
    var sources: [Row]
    /// The part of `products` that is the app's own price.
    var isPaidApp: Bool
    /// In-app purchases of products App Store Connect no longer lists: they
    /// may be a deleted subscription, so they're counted nowhere else.
    var unknown: Int

    var purchases: Int { products.reduce(0) { $0 + $1.purchases } }
    /// In US dollars, after Apple's commission and taxes.
    var proceeds: Decimal { products.reduce(0) { $0 + $1.proceeds } }

    var hasInAppPurchases: Bool { products.contains { $0.id != Self.appID } }

    /// The paid app's row.
    static let appID = "app"
}
