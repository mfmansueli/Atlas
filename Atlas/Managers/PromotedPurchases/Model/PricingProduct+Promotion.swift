//
//  PricingProduct+Promotion.swift
//  Atlas
//

import Foundation

/// What App Store Connect says about promoting a purchase.
extension PricingProduct {
    /// Apple promotes approved purchases only. One whose state Atlas
    /// couldn't read is let through: the push asks App Store Connect.
    var canBePromoted: Bool {
        !isQueuedSubscription && (stateCode == nil || stateCode == "APPROVED")
    }

    /// A consumable shows on the app's page, never in App Store search.
    var isConsumable: Bool {
        isInAppPurchase && inAppPurchaseType == LivePricingMapper.purchaseTypeTitle("CONSUMABLE")
    }
}
