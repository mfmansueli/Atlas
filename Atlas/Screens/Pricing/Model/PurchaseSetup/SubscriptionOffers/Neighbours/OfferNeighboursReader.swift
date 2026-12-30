//
//  OfferNeighboursReader.swift
//  Atlas
//

import Foundation

/// Reads what a proposal needs of the app's other products (`OfferNeighbours`)
/// in one request each: the identifiers the subscription group's offers use,
/// or the names and state of every in-app purchase's offer codes. Pricing
/// has them already. Nothing read leaves them empty: App Store Connect
/// still checks at the push.
@MainActor
struct OfferNeighboursReader {
    let transport: any PushTransport

    /// `GET` the group's subscriptions with their offers' identifiers.
    static func groupPath(groupID: String) -> String {
        "/v1/subscriptionGroups/\(groupID)/subscriptions?include=winBackOffers,promotionalOffers"
            + "&fields%5Bsubscriptions%5D=winBackOffers,promotionalOffers&fields%5BwinBackOffers%5D=offerId"
            + "&fields%5BsubscriptionPromotionalOffers%5D=offerCode&limit%5BwinBackOffers%5D=50&limit%5BpromotionalOffers%5D=50&limit=200"
    }

    /// `GET` the app's in-app purchases with their offer codes.
    static func inAppPurchasesPath(appID: StoreApp.ID) -> String {
        "/v1/apps/\(appID)/inAppPurchasesV2?include=offerCodes&fields%5BinAppPurchases%5D=offerCodes"
            + "&fields%5BinAppPurchaseOfferCodes%5D=name,active&limit%5BofferCodes%5D=50&limit=200"
    }

    /// The offers of the group `subscription` is in, but its own.
    func group(of subscription: PricingProduct, in catalog: PricingCatalog) async -> OfferNeighbours {
        var neighbours = OfferNeighbours()
        let siblings = catalog.siblings(of: subscription)
        neighbours.groupSubscriptionIDs = Set(siblings.map(\.id))
        guard !siblings.isEmpty, let group = catalog.group(containing: subscription.id),
              let read = try? await PushPagedRead.resources(at: Self.groupPath(groupID: group.id), via: transport, note: { _ in })
        else { return neighbours }
        let others = read.data.filter { $0["id"] as? String != subscription.id }
        let ids = Set(others.flatMap { Self.related("winBackOffers", of: $0) + Self.related("promotionalOffers", of: $0) })
        for offer in read.included where ids.contains(offer["id"] as? String ?? "") {
            let attributes = offer["attributes"] as? [String: Any]
            if let identifier = attributes?["offerId"] as? String ?? attributes?["offerCode"] as? String {
                neighbours.groupOfferIDs.insert(identifier)
            }
        }
        return neighbours
    }

    /// The offer codes of the app's in-app purchases, but `purchase`'s.
    func inAppPurchases(besides purchase: PricingProduct, appID: StoreApp.ID) async -> OfferNeighbours {
        var neighbours = OfferNeighbours()
        guard let read = try? await PushPagedRead.resources(at: Self.inAppPurchasesPath(appID: appID), via: transport, note: { _ in })
        else { return neighbours }
        let others = read.data.filter { $0["id"] as? String != purchase.id }
        let ids = Set(others.flatMap { Self.related("offerCodes", of: $0) })
        for code in read.included.compactMap(ExistingInAppPurchaseOfferCode.init) where ids.contains(code.id) {
            neighbours.inAppPurchaseCodeNames.insert(code.name)
            if code.isActive { neighbours.activeInAppPurchaseCodes += 1 }
        }
        return neighbours
    }

    /// The IDs a to-many relationship names.
    private static func related(_ name: String, of resource: [String: Any]) -> [String] {
        let relationships = resource["relationships"] as? [String: Any]
        let data = (relationships?[name] as? [String: Any])?["data"] as? [[String: Any]] ?? []
        return data.compactMap { $0["id"] as? String }
    }
}
