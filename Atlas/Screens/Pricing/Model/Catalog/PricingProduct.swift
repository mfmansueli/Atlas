//
//  PricingProduct.swift
//  Atlas
//

import Foundation

/// One subscription or in-app purchase in the section bar's browser.
struct PricingProduct: Identifiable, Hashable, Sendable {
    /// App Store Connect's resource ID, the one price changes refer to.
    var id: String
    var name: String
    var productID: String
    var period: SubscriptionPeriod?
    var isInAppPurchase: Bool
    /// The in-app purchase type in words (“Non-consumable”), or nil for subscriptions.
    var inAppPurchaseType: String?
    /// Apple's review state in words, such as “Approved”.
    var reviewState: String
    /// The same state as App Store Connect names it ("APPROVED"), when read.
    var stateCode: String?
    /// A subscription's level in its group, 1 the highest; nil when App
    /// Store Connect gave none.
    var groupLevel: Int?
    /// The price in the base territory, nil until it's known.
    var basePrice: Decimal?
    var baseCurrencyCode = "USD"

    /// Whether App Store Connect takes win-back offers for it: a subscription
    /// App Review has approved. One whose state Atlas doesn't know is let
    /// through: the push asks App Store Connect.
    var takesWinBackOffers: Bool {
        guard !isInAppPurchase, !isQueuedSubscription else { return false }
        return !["MISSING_METADATA", "READY_TO_SUBMIT", "WAITING_FOR_REVIEW", "IN_REVIEW", "REJECTED"].contains(stateCode ?? "")
    }

    /// It waits for App Review or is in it: Apple may refuse to change it.
    var isWithAppReview: Bool {
        stateCode == "WAITING_FOR_REVIEW" || stateCode == "IN_REVIEW"
    }

    /// “1 year” for subscriptions, the type for in-app purchases.
    var durationText: String {
        period?.title ?? inAppPurchaseType ?? String(localized: "In-App Purchase")
    }

    /// The base price as the browser and section bar show it (“$39.99”),
    /// “Free” for an in-app purchase at Price Tier 0 (SimProps's 7-day Trial).
    var basePriceText: String? {
        basePrice.map { $0 == 0 ? String(localized: "Free") : CurrencyFormat.format($0, currency: baseCurrencyCode) }
    }

    /// The section bar's second line: “lumen.plus.annual · 1 year · Approved · base $39.99”.
    var subtitle: String {
        var parts = [productID, durationText, reviewState]
        if let basePriceText { parts.append(basePrice == 0 ? basePriceText : String(localized: "base \(basePriceText)")) }
        return parts.joined(separator: " · ")
    }
}
