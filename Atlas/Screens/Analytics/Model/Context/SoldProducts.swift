//
//  SoldProducts.swift
//  Atlas
//

import Foundation

/// What the app sells, by Apple ID, as App Store Connect lists it: tells a
/// one-time purchase from a subscription in reports that call both
/// "In-app purchases".
struct SoldProducts: Hashable, Sendable {
    /// Consumables, non-consumables and non-renewing subscriptions: names
    /// by Apple ID.
    var oneTime: [String: String] = [:]
    var subscriptions: Set<String> = []

    init(oneTime: [String: String] = [:], subscriptions: Set<String> = []) {
        self.oneTime = oneTime
        self.subscriptions = subscriptions
    }

    init(_ catalog: PricingCatalog) {
        oneTime = Dictionary(catalog.inAppPurchases.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        subscriptions = Set(catalog.subscriptions.map(\.id))
    }

    func contains(_ id: String) -> Bool {
        oneTime[id] != nil || subscriptions.contains(id)
    }
}
