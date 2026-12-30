//
//  WaysToPayReader+Prices.swift
//  Atlas
//

import Foundation

/// What Apple would charge: the points it allows, and the other countries'
/// prices for one that's set.
extension WaysToPayReader {
    /// Territories asked for at once, as for any price points.
    private static let batch = AppStoreConnectClient.pricePointTerritoryBatch

    static func monthlyPointsPath(_ subscriptionID: String, yearly: [(territoryID: String, pointID: String)]) -> String {
        "/v1/subscriptions/\(subscriptionID)/pricePoints?filter%5BplanType%5D=\(SubscriptionPlanType.monthly.rawValue)"
            + "&filter%5Bterritory%5D=\(yearly.map(\.territoryID).joined(separator: ","))"
            + "&filter%5BupfrontPricePointId%5D=\(yearly.map(\.pointID).joined(separator: ","))"
            + "&include=territory&fields%5BsubscriptionPricePoints%5D=customerPrice,territory&fields%5Bterritories%5D=currency&limit=8000"
    }

    func monthlyPoints(for product: PricingProduct, yearly: [String: String]) async throws -> [String: PricePointLadder] {
        let wanted = yearly.sorted { $0.key < $1.key }.map { (territoryID: $0.key, pointID: $0.value) }
        var points: [String: [PricePoint]] = [:]
        for start in stride(from: 0, to: wanted.count, by: Self.batch) {
            let batch = Array(wanted[start..<min(start + Self.batch, wanted.count)])
            let document: PricingAPIDocument<SubscriptionPricePointAttributes> = try await PushPagedRead.document(
                at: Self.monthlyPointsPath(product.id, yearly: batch), via: transport
            )
            for point in document.data {
                guard let territoryID = point.related("territory")?.id,
                      let price = point.attributes.customerPrice.flatMap(PushPagedRead.decimal)
                else { continue }
                points[territoryID, default: []].append(PricePoint(customerPrice: price, proceeds: 0, appStoreConnectID: point.id))
            }
        }
        return points.reduce(into: [:]) { ladders, entry in
            ladders[entry.key] = PricePointLadder(
                territoryID: entry.key, currencyCode: WaysToPayText.currency(entry.key).code, points: entry.value
            )
        }
    }

    static func monthlyPricesPath(pointID: String, yearlyPointID: String) -> String {
        "/v1/subscriptionPricePoints/\(pointID)/adjustedEqualizations?filter%5BplanType%5D=\(SubscriptionPlanType.monthly.rawValue)"
            + "&filter%5BupfrontPricePointId%5D=\(yearlyPointID)&include=territory"
            + "&fields%5BsubscriptionPricePoints%5D=customerPrice,territory&fields%5Bterritories%5D=currency&limit=8000"
    }

    func monthlyPrices(from point: WaysToPayPoint, yearlyPointID: String) async throws -> [String: WaysToPayPoint] {
        let document: PricingAPIDocument<SubscriptionPricePointAttributes> = try await PushPagedRead.document(
            at: Self.monthlyPricesPath(pointID: point.pricePointID, yearlyPointID: yearlyPointID), via: transport
        )
        return document.data.reduce(into: [:]) { prices, equalized in
            guard let territoryID = equalized.related("territory")?.id,
                  let price = equalized.attributes.customerPrice.flatMap(PushPagedRead.decimal)
            else { return }
            prices[territoryID] = WaysToPayPoint(price: price, pricePointID: equalized.id)
        }
    }

    static let equalizationsPath = "/v1/subscriptionPriceTierEqualizations"

    /// A `POST` that saves nothing: Apple answers with every country.
    static func equalizationRequest(subscriptionID: String, firstPointID: String, steps: [GroupPriceStep]) -> PushRequest {
        PushPagedRead.request(.post, equalizationsPath, [
            "data": [
                "type": "subscriptionPriceTierEqualizations",
                "attributes": [
                    "additionalPriceTiers": steps.map { ["minQuantity": $0.fromSeats, "subscriptionPricePointId": $0.pricePointID] as [String: Any] },
                ],
                "relationships": [
                    "subscription": ["data": ["type": "subscriptions", "id": subscriptionID]],
                    "basePricePoint": ["data": ["type": "subscriptionPricePoints", "id": firstPointID]],
                ],
            ],
        ])
    }

    func groupPrices(for product: PricingProduct, firstPointID: String, steps: [GroupPriceStep]) async throws -> [String: EqualizedGroupPrice] {
        let response = try await transport.send(Self.equalizationRequest(subscriptionID: product.id, firstPointID: firstPointID, steps: steps))
        let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
        let attributes = (object?["data"] as? [String: Any])?["attributes"] as? [String: Any]
        guard let list = attributes?["equalizedPrices"] as? [[String: Any]] else { throw AppStoreConnectError.unexpectedPayload }
        return list.reduce(into: [:]) { prices, entry in
            guard let territoryID = entry["territoryId"] as? String, let first = entry["basePricePointId"] as? String else { return }
            let tiers = entry["additionalPriceTiers"] as? [[String: Any]] ?? []
            let points = tiers.compactMap { tier -> (Int, String)? in
                guard let seats = tier["minQuantity"] as? Int, let point = tier["subscriptionPricePointId"] as? String else { return nil }
                return (seats, point)
            }
            prices[territoryID] = EqualizedGroupPrice(firstPointID: first, points: Dictionary(points) { first, _ in first })
        }
    }
}
