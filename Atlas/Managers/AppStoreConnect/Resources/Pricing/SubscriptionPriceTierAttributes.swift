//
//  SubscriptionPriceTierAttributes.swift
//  Atlas
//

import Foundation

/// Attributes of a `subscriptionPriceTiers` resource: `minQuantity`, the
/// seat its price starts at.
struct SubscriptionPriceTierAttributes: Decodable, Sendable {
    var minQuantity: Int?
}
