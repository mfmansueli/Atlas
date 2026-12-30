//
//  SubscriptionStartingPrices+Requests.swift
//  Atlas
//

import Foundation

// The two ways starting prices go out: many in one `PATCH`, or one `POST`
// per territory. Each says it's the price paid up front (`planType`), until
// App Store Connect refuses that.
extension SubscriptionStartingPrices {
    /// `POST` one territory's price, at once.
    func price(territoryID: String, pricePointID: String, plan: SubscriptionPlanType? = .upfront) -> PushRequest {
        var create = SubscriptionPriceCreateRequest(
            subscriptionID: subscriptionID, territoryID: territoryID, pricePointID: pricePointID, preserveCurrentPrice: false
        )
        create.data.attributes.planType = plan
        return create.request
    }

    /// `PATCH` the subscription with `prices` as inline creates
    /// (`${price1}`, …), each starting at once for everyone.
    func batch(_ prices: [TerritoryPrice], plan: SubscriptionPlanType? = .upfront) -> PushRequest {
        let localIDs = prices.indices.map { "${price\($0 + 1)}" }
        var attributes: [String: Any] = ["preserveCurrentPrice": false]
        if let plan { attributes["planType"] = plan.rawValue }
        let included: [[String: Any]] = zip(localIDs, prices).map { localID, price in
            [
                "type": "subscriptionPrices",
                "id": localID,
                "attributes": attributes,
                "relationships": [
                    "subscription": ["data": ["type": "subscriptions", "id": subscriptionID]],
                    "territory": ["data": ["type": "territories", "id": price.territoryID]],
                    "subscriptionPricePoint": ["data": ["type": "subscriptionPricePoints", "id": price.pricePointID]],
                ],
            ]
        }
        return PushPagedRead.request(.patch, "/v1/subscriptions/\(subscriptionID)", [
            "data": [
                "type": "subscriptions",
                "id": subscriptionID,
                "relationships": ["prices": ["data": localIDs.map { ["type": "subscriptionPrices", "id": $0] }]],
            ],
            "included": included,
        ])
    }

    /// One territory's price, again without the plan when that's what App
    /// Store Connect refuses.
    @MainActor
    func sendAlone(_ price: TerritoryPrice, plan: SubscriptionPlanType?, via transport: any PushTransport) async throws -> AppStoreConnectResponse {
        do {
            return try await transport.send(self.price(territoryID: price.territoryID, pricePointID: price.pricePointID, plan: plan))
        } catch let error as AppStoreConnectError where plan != nil && error.isPlanTypeRefusal {
            return try await transport.send(self.price(territoryID: price.territoryID, pricePointID: price.pricePointID, plan: nil))
        }
    }
}
