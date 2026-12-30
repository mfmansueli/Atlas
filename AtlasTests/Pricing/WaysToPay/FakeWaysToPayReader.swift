//
//  FakeWaysToPayReader.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Answers Ways to Pay's reads with what a test gives it, and counts them.
@MainActor
final class FakeWaysToPayReader: WaysToPayReading {
    var answer: WaysToPay
    /// Apple's prices for the other countries; one missing is worked out.
    var months: [String: WaysToPayPoint] = [:]
    var groups: [String: EqualizedGroupPrice] = [:]
    /// Thrown by every read while set.
    var error: (any Error)?
    private(set) var reads: [String] = []

    init(_ answer: WaysToPay = WaysToPayFixtures.ways()) {
        self.answer = answer
    }

    func ways(for _: PricingProduct) async throws -> WaysToPay {
        try note("ways")
        return answer
    }

    func monthlyPoints(for _: PricingProduct, yearly: [String: String]) async throws -> [String: PricePointLadder] {
        try note("points \(yearly.keys.sorted().joined(separator: ","))")
        return yearly.keys.reduce(into: [:]) { $0[$1] = WaysToPayFixtures.monthlyLadder($1) }
    }

    func monthlyPrices(from point: WaysToPayPoint, yearlyPointID: String) async throws -> [String: WaysToPayPoint] {
        try note("months \(point.pricePointID) \(yearlyPointID)")
        return months
    }

    func groupPrices(for _: PricingProduct, firstPointID: String, steps: [GroupPriceStep]) async throws -> [String: EqualizedGroupPrice] {
        try note("groups \(firstPointID) \(steps.map(\.pricePointID).joined(separator: ","))")
        return groups
    }

    private func note(_ read: String) throws {
        reads.append(read)
        if let error { throw error }
    }
}
