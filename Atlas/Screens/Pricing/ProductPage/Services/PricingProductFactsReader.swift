//
//  PricingProductFactsReader.swift
//  Atlas
//

import Foundation

/// Reads a product's availability and Family Sharing with the push's
/// transport (the API client), read-only: `GET /v1/subscriptions/{id}` or
/// `GET /v2/inAppPurchases/{id}` for `familySharable`, then its
/// availability (the one offers are priced from) and that availability's
/// territories; a subscription's plan by plan. A product with no
/// availability yet is available nowhere.
struct PricingProductFactsReader: PricingProductFactsReading {
    let transport: any PushTransport

    /// `GET` the product with its `familySharable` attribute alone.
    static func productPath(for product: PricingProduct) -> String {
        product.isInAppPurchase
            ? "/v2/inAppPurchases/\(product.id)?fields%5BinAppPurchases%5D=familySharable"
            : "/v1/subscriptions/\(product.id)?fields%5Bsubscriptions%5D=familySharable"
    }

    func facts(for product: PricingProduct) async throws -> PricingProductFacts {
        var facts = PricingProductFacts()
        let response = try await transport.fetch(Self.productPath(for: product))
        facts.isFamilySharable = Self.attributes(in: response.data)?["familySharable"] as? Bool
        if product.isInAppPurchase {
            let availability = try await InAppPurchaseAvailabilityReader(purchaseID: product.id).availability(via: transport) { _ in }
            facts.availableInNewTerritories = availability?.availableInNewTerritories
            facts.availableTerritoryCount = availability?.territoryIDs.count ?? 0
            return facts
        }
        facts.availableTerritoryCount = 0
        for plan in try await SubscriptionAvailabilityReader(subscriptionID: product.id).plans(via: transport, note: { _ in }) {
            let count = try await PushPagedRead.resources(at: plan.territoriesPath, via: transport) { _ in }.data.count
            switch plan.plan {
            case .upfront:
                facts.availableTerritoryCount = count
                facts.availableInNewTerritories = plan.availableInNewTerritories
            case .monthly:
                facts.monthlyPlanTerritoryCount = count
            }
        }
        return facts
    }

    private static func attributes(in data: Data) -> [String: Any]? {
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        return (object?["data"] as? [String: Any])?["attributes"] as? [String: Any]
    }
}
