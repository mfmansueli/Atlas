//
//  HoldingPricingServices.swift
//  AtlasTests
//

#if DEBUG
import Foundation
@testable import Atlas

/// Lumen Journal's sample prices, whose catalog doesn't come while
/// `isHeld`, as when Apple asks for fewer requests.
@MainActor
final class HoldingPricingServices: PricingServices {
    private let base = SamplePricingServices()
    var isHeld = false
    private(set) var catalogReads = 0

    func summary(for app: StoreApp) async throws -> PricingSummary {
        try await base.summary(for: app)
    }

    func catalog(for app: StoreApp) async throws -> PricingCatalog {
        catalogReads += 1
        while isHeld {
            await Task.yield()
        }
        return try await base.catalog(for: app)
    }

    func priceSheet(for product: PricingProduct, commission: Commission) async throws -> ProductPriceSheet {
        try await base.priceSheet(for: product, commission: commission)
    }

    func ladders(for product: PricingProduct, territoryIDs: [String], commission: Commission) async throws -> [String: PricePointLadder] {
        try await base.ladders(for: product, territoryIDs: territoryIDs, commission: commission)
    }

    func indexSnapshot() -> PriceIndexSnapshot {
        base.indexSnapshot()
    }
}
#endif
