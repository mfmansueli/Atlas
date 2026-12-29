//
//  IntroductoryOfferEverywhere+Batches.swift
//  Atlas
//

import Foundation

// The offer in many countries per request: `PATCH /v1/subscriptions/{id}`
// with up to `SubscriptionStartingPrices.batchSize` inline
// `SubscriptionIntroductoryOfferInlineCreate`s (API 4.6.1), as the starting
// prices go. Apple doesn't say whether a second `PATCH` adds to the first
// one's offers or takes their place, so it's only for a subscription
// without any offer, and what App Store Connect has afterward is read back:
// a country without its offer gets its own `POST`.
extension IntroductoryOfferEverywhere {
    /// How long App Store Connect gets to show offers it took before they
    /// count as missing.
    static let settle: Duration = .seconds(2)

    /// `PATCH` the subscription with the offer in `territories` as inline
    /// creates (`${offer1}`, …).
    func batch(_ territories: [String], points: [String: String]) -> PushRequest {
        let localIDs = territories.indices.map { "${offer\($0 + 1)}" }
        let included = zip(localIDs, territories).map { localID, territory in
            var offer = document(territoryID: territory, pricePointID: points[territory])["data"] as? [String: Any] ?? [:]
            offer["id"] = localID
            return offer
        }
        return PushPagedRead.request(.patch, "/v1/subscriptions/\(subscriptionID)", [
            "data": [
                "type": "subscriptions",
                "id": subscriptionID,
                "relationships": ["introductoryOffers": ["data": localIDs.map { ["type": "subscriptionIntroductoryOffers", "id": $0] }]],
            ],
            "included": included,
        ])
    }

    /// Sends the batches. Returns the countries that still have no offer,
    /// and Apple's refusal of a batch, which leaves the rest of them.
    @MainActor
    func sendBatches(
        _ missing: [String],
        points: [String: String],
        via transport: any PushTransport,
        settle: Duration,
        report: (PushStepPartsEvent) -> Void,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> (left: [String], refusal: AppStoreConnectError?) {
        var left = missing[...]
        var refusal: AppStoreConnectError?
        while refusal == nil, !left.isEmpty {
            let chunk = Array(left.prefix(SubscriptionStartingPrices.batchSize))
            report(.changed(chunk, .sending))
            do {
                let response = try await transport.send(batch(chunk, points: points))
                note(response.rateLimit)
                left.removeFirst(chunk.count)
                report(.changed(chunk, .done))
            } catch let error as AppStoreConnectError where error.isRefusal {
                // Refused whole: nothing of it was made.
                report(.changed(chunk, .waiting))
                refusal = error
            } catch {
                report(.changed(chunk, PushProgressState(partError: error)))
                throw error
            }
        }
        guard left.count < missing.count else { return (missing, refusal) }
        var made = try await territoriesWithAnOffer(via: transport, note: note)
        if !missing.dropLast(left.count).allSatisfy(made.contains) {
            try await Task.sleep(for: settle)
            made = try await territoriesWithAnOffer(via: transport, note: note)
        }
        let without = missing.filter { !made.contains($0) }
        report(.changed(without, .waiting))
        return (without, refusal)
    }
}
