//
//  OfferNeighbours.swift
//  Atlas
//

import Foundation

/// What the app's other products hold that an offer can't repeat or adds
/// up with: an offer ID is unique in its subscription group, a custom code
/// belongs to one offer of the app while it redeems, and an app's in-app
/// purchases share ten active offer codes and their names.
struct OfferNeighbours: Hashable, Sendable {
    /// The App Store Connect IDs of the group's other subscriptions, to find
    /// their offers waiting in Review & Push.
    var groupSubscriptionIDs: Set<String> = []
    /// The identifiers of their win-back and promotional offers.
    var groupOfferIDs: Set<String> = []
    /// The custom codes other products' offers redeem now.
    var customCodes: Set<String> = []
    /// The names of other in-app purchases' offer codes, and how many of
    /// those are active.
    var inAppPurchaseCodeNames: Set<String> = []
    var activeInAppPurchaseCodes = 0

    init() {}

    /// From what Pricing read of every product.
    init(of product: PricingProduct, in catalog: PricingCatalog, extras: [String: PurchaseExtras]) {
        let siblings = catalog.siblings(of: product)
        groupSubscriptionIDs = Set(siblings.map(\.id))
        for sibling in siblings {
            guard let read = extras[sibling.id] else { continue }
            groupOfferIDs.formUnion(read.winBackOffers.map(\.offerID))
            groupOfferIDs.formUnion(read.promotionalOffers.map(\.identifier))
        }
        for (id, read) in extras where id != product.id {
            customCodes.formUnion(ExistingOfferCode.activeCustomCodes(of: read.offerCodes))
            customCodes.formUnion(ExistingInAppPurchaseOfferCode.activeCustomCodes(of: read.inAppPurchaseOfferCodes))
            inAppPurchaseCodeNames.formUnion(read.inAppPurchaseOfferCodes.map(\.name))
            activeInAppPurchaseCodes += read.inAppPurchaseOfferCodes.count(where: \.isActive)
        }
    }
}
