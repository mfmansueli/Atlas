//
//  MonthlyPlanAvailabilityTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Where people can pay monthly, as Apple gets it.
@MainActor
@Suite("Monthly payments availability")
struct MonthlyPlanAvailabilityTests {
    private func availability(id: String? = nil, _ territoryIDs: [String], isEverywhere: Bool = true) -> MonthlyPlanAvailability {
        MonthlyPlanAvailability(
            subscriptionID: "year", availabilityID: id, territoryIDs: territoryIDs, isEverywhere: isEverywhere, was: [String]?.none
        )
    }

    private func data(_ request: PushRequest) throws -> [String: Any] {
        try #require(PushPagedRead.body(of: request)?["data"] as? [String: Any])
    }

    @Test func theQueuedStepIsReadBack() {
        let step = availability(id: "av2", ["GBR", "DEU"])
        #expect(step.territoryIDs == ["DEU", "GBR"])
        #expect(MonthlyPlanAvailability(step.request) == step)
        #expect(MonthlyPlanAvailability(PushRequest(method: .post, path: "/v1/subscriptionPrices")) == nil)
    }

    @Test func theFirstOfferNamesItsPlan() throws {
        let data = try data(availability(["DEU"]).creation)
        let attributes = try #require(data["attributes"] as? [String: Any])
        #expect(attributes["planType"] as? String == "MONTHLY")
        #expect(attributes["availableInNewTerritories"] as? Bool == true)
        #expect(PushPagedRead.relationshipID("subscription", of: data) == "year")
    }

    /// Apple takes the plan only when it's made.
    @Test func anUpdateDoesntNameIt() throws {
        let request = availability(["DEU"], isEverywhere: false).update("av2")
        #expect(request.method == .patch)
        #expect(request.path == "/v1/subscriptionPlanAvailabilities/av2")
        let attributes = try #require(data(request)["attributes"] as? [String: Any])
        #expect(attributes["planType"] == nil)
        #expect(attributes["availableInNewTerritories"] as? Bool == false)
    }

    /// Nothing to stop where it never started.
    @Test func stoppingWhatWasNeverOfferedWritesNothing() async throws {
        let transport = WaysToPayTransport()
        try await availability([], isEverywhere: false).send(via: transport) { _ in }
        #expect(transport.log.isEmpty)
    }

    @Test func oneThatsThereIsUpdated() async throws {
        let transport = WaysToPayTransport(offered: ["DEU"])
        try await availability(["DEU", "GBR"]).send(via: transport) { _ in }
        #expect(transport.log == ["OFFER DEU,GBR", "UPDATE DEU,GBR"])
        #expect(transport.offered == ["DEU", "GBR"])
    }
}
