//
//  SubscriptionPriceTierReader.swift
//  Atlas
//

import Foundation

/// Reads a subscription's group prices. A price names its steps by ID
/// alone, and the steps' own list has what each costs without saying where,
/// so the two are put together by ID.
struct SubscriptionPriceTierReader: Hashable, Sendable {
    var subscriptionID: String

    /// `GET` every step of the subscription with its price.
    var path: String {
        "/v1/subscriptionPriceTiers?filter%5Bsubscription%5D=\(subscriptionID)&include=subscriptionPricePoint"
            + "&fields%5BsubscriptionPriceTiers%5D=minQuantity,subscriptionPricePoint"
            + "&fields%5BsubscriptionPricePoints%5D=customerPrice&limit=200"
    }

    /// Every step by its resource ID.
    @MainActor
    func steps(
        via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void = { _ in }
    ) async throws -> [String: GroupPriceStep] {
        let document: PricingAPIDocument<SubscriptionPriceTierAttributes> = try await PushPagedRead.document(at: path, via: transport, note: note)
        let points = document.includedByKey()
        return document.data.reduce(into: [:]) { steps, tier in
            guard let quantity = tier.attributes.minQuantity, let point = tier.related("subscriptionPricePoint"),
                  let price = points[point]?.attributes?.customerPrice.flatMap(PushPagedRead.decimal)
            else { return }
            steps[tier.id] = GroupPriceStep(fromSeats: quantity, price: price, pricePointID: point.id)
        }
    }

    /// The steps of one price, fewest seats first; nil when one of them
    /// isn't in `steps`, so nobody takes half a set for a whole one.
    static func steps(of price: SubscriptionPriceReading.Price, in steps: [String: GroupPriceStep]) -> [GroupPriceStep]? {
        let tiers = price.relatedAll("additionalPriceTiers")
        let found = tiers.compactMap { steps[$0.id] }
        guard found.count == tiers.count else { return nil }
        return found.sorted { $0.fromSeats < $1.fromSeats }
    }
}
