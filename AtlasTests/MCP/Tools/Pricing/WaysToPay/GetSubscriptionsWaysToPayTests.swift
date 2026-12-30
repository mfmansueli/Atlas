//
//  GetSubscriptionsWaysToPayTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `get_subscriptions` with `waysToPay: true`: what's on, off, scheduled,
/// waiting or unknown.
@MainActor
@Suite("get_subscriptions · ways to pay")
struct GetSubscriptionsWaysToPayTests {
    private typealias Fixtures = MCPPricingFixtures
    private let changes = ChangeQueue()
    private let store = WaysToPaySuggestionStore()

    private func subscription(
        _ productID: String = Fixtures.annual, state: WaysToPayDebugState, asks: Bool = true
    ) async throws -> JSONValue {
        let store = store
        let tool = GetSubscriptionsTool(suggestions: { store }, waysReader: { _ in DebugWaysToPayReader(state: state) })
        var arguments: [String: JSONValue] = ["appId": .string(Fixtures.lumen)]
        if asks { arguments["waysToPay"] = true }
        let outcome = try await Fixtures.call(tool, arguments, changes: changes)
        let subscriptions = outcome.result["groups"]?.arrayValue?.flatMap { $0["subscriptions"]?.arrayValue ?? [] } ?? []
        return try #require(subscriptions.first { $0["id"]?.stringValue == productID })
    }

    private func ways(_ productID: String = Fixtures.annual, state: WaysToPayDebugState) async throws -> JSONValue {
        try #require(await subscription(productID, state: state)["waysToPay"])
    }

    /// It reads more of Apple's hourly quota, so only when asked.
    @Test func itsLeftOutUnlessAsked() async throws {
        #expect(try await subscription(state: .live, asks: false)["waysToPay"] == nil)
    }

    @Test func whatsOff() async throws {
        let ways = try await ways(state: .off)
        #expect(ways["monthly"]?["state"] == "off")
        #expect(ways["monthly"]?["countriesAppleAllows"] == .int(173))
        #expect(ways["groups"]?["state"] == "off")
        #expect(ways["queued"] == nil)
    }

    @Test func whatsOn() async throws {
        let ways = try await ways(state: .live)
        #expect(ways["monthly"]?["state"] == "on")
        #expect(ways["monthly"]?["territory"] == "DEU")
        #expect(ways["monthly"]?["monthlyPrice"] == .double(3.99))
        #expect(ways["groups"]?["state"] == "on")
        let steps = try #require(ways["groups"]?["steps"]?.arrayValue)
        #expect(steps.map { $0["fromSeats"] } == [.int(2), .int(10), .int(50)])
        #expect(ways["groups"]?["note"] != nil)
    }

    @Test func whatsScheduled() async throws {
        let scheduled = try #require(await ways(state: .scheduled)["groups"]?["scheduled"])
        #expect(scheduled["startDate"] == "2027-01-15")
        #expect(scheduled["territory"] == "USA")
    }

    /// What couldn't be read never looks like off.
    @Test func whatCouldntBeRead() async throws {
        for state in [WaysToPayDebugState.unread, .failed] {
            let ways = try await ways(state: state)
            #expect(ways["monthly"]?["state"] == "unknown")
            #expect(ways["groups"]?["state"] == "unknown")
        }
    }

    @Test func whatCantBe() async throws {
        #expect(try await ways(SamplePricingCatalog.lumenMonthlyID, state: .off)["monthly"]?["state"] == "notPossible")
        let family = try await ways(state: .familySharing)["groups"]
        #expect(family?["state"] == "notPossible")
        #expect(family?["familySharing"] == true)
    }

    @Test func whatWaitsForThePerson() async throws {
        store.add(DebugWaysToPay.suggestion(.groups, productID: Fixtures.annual), for: Fixtures.lumen)
        let product = try #require(SamplePricingCatalog.catalog(for: Fixtures.lumen).product(id: Fixtures.annual))
        let factory = WaysToPayChangeFactory(appID: Fixtures.lumen, product: product, ways: DebugWaysToPay.ways(for: product, state: .off))
        let point = WaysToPayPoint(price: PricingFixtures.money("3.99"), pricePointID: "m-DEU")
        try changes.upsert(#require(factory.monthly(MonthlyPlanDraft(territoryID: "DEU", prices: ["DEU": point]))))

        let ways = try await ways(state: .off)
        #expect(ways["suggestions"]?.arrayValue?.map { $0["suggestionId"] } == ["wtp-groups"])
        #expect(ways["queued"]?.arrayValue?.map { $0["way"] } == ["monthly"])
    }
}
#endif
