//
//  DebugWaysToPayReader.swift
//  Atlas
//

#if DEBUG
import Foundation

/// `WaysToPayReading` for DEBUG scenes: Lumen's canned ways to pay. Never
/// contacts App Store Connect.
struct DebugWaysToPayReader: WaysToPayReading {
    var state = WaysToPayDebugState.off

    func ways(for product: PricingProduct) async throws -> WaysToPay {
        switch state {
        case .loading: try await Task.sleep(for: .seconds(3600))
        case .failed:
            throw AppStoreConnectError.server(statusCode: 500, code: "UNEXPECTED_ERROR", detail: "An unexpected error occurred on the server side.")
        case .off, .live, .scheduled, .familySharing, .unread: break
        }
        return DebugWaysToPay.ways(for: product, state: state)
    }

    func monthlyPoints(for product: PricingProduct, yearly: [String: String]) async throws -> [String: PricePointLadder] {
        let ways = DebugWaysToPay.ways(for: product, state: state)
        return yearly.keys.reduce(into: [:]) { ladders, id in
            guard let price = ways.prices[id]?.price else { return }
            ladders[id] = DebugWaysToPay.monthlyLadder(yearly: price, in: id)
        }
    }

    /// The same share of each yearly price, as Apple's automatic prices.
    func monthlyPrices(from point: WaysToPayPoint, yearlyPointID: String) async throws -> [String: WaysToPayPoint] {
        guard let product = SamplePricingCatalog.catalog(for: DebugFixtures.AppID.lumen).product(id: SamplePricingCatalog.lumenAnnualID) else { return [:] }
        let ways = DebugWaysToPay.ways(for: product, state: state)
        guard let base = ways.prices.first(where: { $0.value.pricePointID == yearlyPointID })?.value.price, base > 0 else { return [:] }
        // A tenth, as the board's prices are; another price moves them all.
        let share = (point.price / base).rounded(scale: 3)
        return ways.prices.reduce(into: [:]) { prices, entry in
            let price = DebugWaysToPay.month(entry.value.price, in: entry.key, share: share)
            prices[entry.key] = WaysToPayPoint(price: price, pricePointID: DebugWaysToPay.monthlyPointID(price, in: entry.key))
        }
    }

    /// Nothing from Apple: each country's steps are worked out from its own
    /// price.
    func groupPrices(for _: PricingProduct, firstPointID _: String, steps _: [GroupPriceStep]) async throws -> [String: EqualizedGroupPrice] {
        [:]
    }
}
#endif
