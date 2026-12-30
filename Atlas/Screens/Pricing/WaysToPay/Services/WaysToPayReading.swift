//
//  WaysToPayReading.swift
//  Atlas
//

import Foundation

/// Reads how people can pay for a subscription, and what Apple would charge
/// in the other countries. Nothing here changes App Store Connect.
@MainActor
protocol WaysToPayReading {
    func ways(for product: PricingProduct) async throws -> WaysToPay
    /// Apple's points for a month, by territory, for the yearly price each
    /// has now (its point's ID).
    func monthlyPoints(for product: PricingProduct, yearly: [String: String]) async throws -> [String: PricePointLadder]
    /// The monthly price of every other country that goes with `point`.
    func monthlyPrices(from point: WaysToPayPoint, yearlyPointID: String) async throws -> [String: WaysToPayPoint]
    /// The steps of every other country that go with `steps`.
    func groupPrices(for product: PricingProduct, firstPointID: String, steps: [GroupPriceStep]) async throws -> [String: EqualizedGroupPrice]
}
