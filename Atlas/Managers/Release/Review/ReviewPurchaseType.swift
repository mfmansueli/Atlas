//
//  ReviewPurchaseType.swift
//  Atlas
//

import Foundation

/// The four types App Review counts apart: the first purchase of each has
/// to go with a new version of the app.
enum ReviewPurchaseType: String, CaseIterable, Hashable, Sendable {
    case autoRenewable = "AUTO_RENEWABLE_SUBSCRIPTION"
    case consumable = "CONSUMABLE"
    case nonConsumable = "NON_CONSUMABLE"
    case nonRenewing = "NON_RENEWING_SUBSCRIPTION"

    /// "Subscription", for the facts.
    var title: String {
        switch self {
        case .autoRenewable: String(localized: "Subscription", comment: "kind:label · a purchase’s type, in the Submit sheet")
        case .consumable: String(localized: "Consumable purchase", comment: "kind:label · a purchase’s type, in the Submit sheet")
        case .nonConsumable: String(localized: "One-time purchase", comment: "kind:label · a purchase’s type, in the Submit sheet")
        case .nonRenewing: String(localized: "Subscription that doesn’t renew", comment: "kind:label · a purchase’s type, in the Submit sheet")
        }
    }

    /// Why it can't go by itself.
    var firstText: String {
        switch self {
        case .autoRenewable:
            String(localized: "Your first subscription has to go with a new version.", comment: "kind:description · why a purchase can’t go alone")
        case .consumable:
            String(localized: "Your first consumable purchase has to go with a new version.", comment: "kind:description · why a purchase can’t go alone")
        case .nonConsumable:
            String(localized: "Your first one-time purchase has to go with a new version.", comment: "kind:description · why a purchase can’t go alone")
        case .nonRenewing:
            String(
                localized: "Your first subscription that doesn’t renew has to go with a new version.",
                comment: "kind:description · why a purchase can’t go alone"
            )
        }
    }
}
