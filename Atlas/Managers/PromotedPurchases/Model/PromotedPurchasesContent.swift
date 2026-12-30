//
//  PromotedPurchasesContent.swift
//  Atlas
//

import Foundation

/// What App Store Connect has about an app's promoted purchases.
struct PromotedPurchasesContent: Hashable, Sendable {
    /// Those people can see or will, in Apple's order.
    var promotions: [PromotedPurchase] = []
    /// Those turned off in App Store Connect: adding one turns it back on
    /// instead of making another.
    var disabled: [PromotedPurchase] = []
    /// Each promoted purchase's versions, by `PromotedPurchaseOwner.key`.
    var versions: [String: [PurchaseVersion]] = [:]

    func history(of owner: PromotedPurchaseOwner) -> PurchaseVersionHistory {
        PurchaseVersionHistory(versions[owner.key] ?? [])
    }

    func promotion(of owner: PromotedPurchaseOwner) -> PromotedPurchase? {
        promotions.first { $0.owner == owner }
    }

    /// The purchases in Apple's order.
    var order: [PromotedPurchaseOwner] { promotions.map(\.owner) }
}
