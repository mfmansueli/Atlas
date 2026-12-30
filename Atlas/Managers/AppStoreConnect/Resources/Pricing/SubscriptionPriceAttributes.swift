//
//  SubscriptionPriceAttributes.swift
//  Atlas
//

import Foundation

/// The fields Atlas reads from a `subscriptionPrices` resource. A nil
/// `startDate` is the price the subscription started with.
struct SubscriptionPriceAttributes: Decodable, Sendable {
    var startDate: String?
    /// Kept for the subscribers who had it when a newer one started.
    var preserved: Bool?
    /// `UPFRONT` or `MONTHLY` (`SubscriptionPlanType`).
    var planType: String?

    /// Which way of paying the price is for. An answer that doesn't say is
    /// from before a year could be paid monthly: paid up front.
    var plan: SubscriptionPlanType? {
        guard let planType else { return .upfront }
        return SubscriptionPlanType(rawValue: planType)
    }
}
