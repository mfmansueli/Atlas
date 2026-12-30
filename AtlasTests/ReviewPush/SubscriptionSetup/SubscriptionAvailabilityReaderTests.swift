//
//  SubscriptionAvailabilityReaderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Where a subscription is sold, plan by plan, with the resource from
/// before the plans for the ones App Store Connect doesn't list.
@MainActor
@Suite("SubscriptionAvailabilityReader")
struct SubscriptionAvailabilityReaderTests {
    private typealias Fixtures = SubscriptionPlanFixtures
    private let reader = SubscriptionAvailabilityReader(subscriptionID: "sub9")

    @Test func thePlanPaidUpFrontIsTheOneRead() async throws {
        let transport = FakePushTransport(remote: Fixtures.plans(
            [("m1", "MONTHLY", ["USA"]), ("u1", "UPFRONT", ["USA", "JPN"])], subscriptionID: "sub9"
        ))
        #expect(try await reader.territoryIDs(via: transport) { _ in } == ["USA", "JPN"])
        #expect(transport.fetched == [reader.plansPath, Fixtures.territoriesPath("subscriptionPlanAvailabilities", id: "u1")])
        let plans = try await reader.plans(via: transport) { _ in }
        #expect(plans.map(\.plan) == [.monthly, .upfront])
        #expect(plans.allSatisfy { !$0.isDeprecated && $0.availableInNewTerritories == true })
    }

    @Test func theDeprecatedResourceAnswersWithoutPlans() async throws {
        let transport = FakePushTransport(remote: Fixtures.deprecatedRemote(subscriptionID: "sub9", territories: ["BRA"]))
        #expect(try await reader.territoryIDs(via: transport) { _ in } == ["BRA"])
        #expect(transport.fetched == [
            reader.plansPath, reader.deprecatedPath, Fixtures.territoriesPath("subscriptionAvailabilities", id: "old1"),
        ])
    }

    /// A plan type Apple adds later is neither.
    @Test func anUnknownPlanIsLeftOut() async throws {
        let transport = FakePushTransport(remote: Fixtures.plans([("w1", "WEEKLY", ["USA"])], subscriptionID: "sub9"))
        #expect(try await reader.plans(via: transport) { _ in }.isEmpty)
        #expect(try await reader.territoryIDs(via: transport) { _ in }.isEmpty)
    }
}
