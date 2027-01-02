//
//  ProposePriceScheduleToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

@MainActor
@Suite("propose_price_schedule")
struct ProposePriceScheduleToolTests {
    private typealias Fixtures = MCPPricingFixtures
    private let changes = ChangeQueue()
    /// 25 Nov 2026, noon in the Mac's calendar.
    private let today = Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 25, hour: 12)) ?? .now

    private func schedule(_ arguments: [String: JSONValue], product: String = Fixtures.annual) async throws -> MCPToolOutcome {
        var arguments = arguments
        arguments["appId"] = .string(Fixtures.lumen)
        arguments["productId"] = .string(product)
        let today = today
        return try await Fixtures.call(ProposePriceScheduleTool(now: { today }), arguments, changes: changes)
    }

    private func queueTwoPrices() async throws {
        let prices: [JSONValue] = [["territory": "BRA", "price": .double(109.9)], ["territory": "USA", "price": .double(44.99)]]
        _ = try await Fixtures.call(
            ProposePricesTool(),
            ["appId": .string(Fixtures.lumen), "productId": .string(Fixtures.annual), "prices": .array(prices)],
            changes: changes
        )
    }

    @Test func aStartDayGoesOnEveryPriceChange() async throws {
        try await queueTwoPrices()
        try changes.upsert(Fixtures.personsChange("IND", to: "99"))

        let outcome = try await schedule(["startDate": "2026-12-01", "preserveCurrentPrice": false])

        #expect(outcome.result["status"] == "queued")
        #expect(outcome.result["changes"] == 3)
        #expect(outcome.result["startDate"] == "2026-12-01")
        let expected = PriceSchedule(startDay: "2026-12-01", preservesCurrentPrice: false)
        for id in ["BRA", "USA", "IND"] {
            let change = try #require(changes.change(id: Fixtures.changeID(id)))
            #expect(PriceSchedule(change: change) == expected)
            #expect(change.groupNote == expected.note)
        }
        let increases = try #require(outcome.result["increases"]?.arrayValue)
        let raised = increases.compactMap { $0["territory"]?.stringValue }
        #expect(raised.contains("USA"))
        #expect(!raised.contains("BRA"))
    }

    @Test func nowAndTheSameScheduleAgain() async throws {
        try await queueTwoPrices()
        _ = try await schedule(["startDate": "2026-12-01"])
        let now = try await schedule(["startDate": "now"])
        #expect(now.result["status"] == "queued")
        let brazil = try #require(changes.change(id: Fixtures.changeID("BRA")))
        #expect(PriceSchedule(change: brazil) == .immediate)
        let again = try await schedule([:])
        #expect(again.result["status"] == "unchanged")
    }

    @Test func aDayBeforeTomorrowOrNotADayIsRefused() async throws {
        try await queueTwoPrices()
        await #expect(throws: MCPToolError.self) { try await schedule(["startDate": "2026-11-25"]) }
        await #expect(throws: MCPToolError.self) { try await schedule(["startDate": "December 1"]) }
        await #expect(throws: MCPToolError.self) { try await schedule(["startDate": "2026-02-30"]) }
        #expect(try ProposePriceScheduleTool.startDay("2026-11-26", today: today) == "2026-11-26")
    }

    @Test func nothingWaitingIsRefused() async throws {
        let outcome = try await schedule(["startDate": "2026-12-01"])
        #expect(outcome.result["status"] == "refused")
        #expect(outcome.result["reason"]?.stringValue?.contains("propose_prices") == true)
    }

    /// The purchase's one change moves to the day, with the prices it has.
    @Test func anInAppPurchasesPricesMoveToADay() async throws {
        let sheet = try Fixtures.sheet(Fixtures.lifetime)
        let current = try #require(sheet.prices["BRA"]?.current.customerPrice)
        let lower = try #require(sheet.ladders["BRA"]?.points.last { $0.customerPrice < current })
        let id = InAppPurchaseCountryPrices.changeID(productID: Fixtures.lifetime)
        let nothing = try await schedule(["startDate": "2026-12-01"], product: Fixtures.lifetime)
        #expect(nothing.result["status"] == "refused")
        _ = try await Fixtures.call(
            ProposePricesTool(),
            [
                "appId": .string(Fixtures.lumen), "productId": .string(Fixtures.lifetime), "territory": "BRA",
                "price": MCPPriceValue.json(lower.customerPrice),
            ],
            changes: changes
        )

        let outcome = try await schedule(["startDate": "2026-12-01"], product: Fixtures.lifetime)
        #expect(outcome.result["status"] == "queued")
        #expect(outcome.result["changeId"] == .string(id))
        let change = try #require(changes.change(id: id))
        #expect(InAppPurchaseCountryPrices.startDay(of: change) == "2026-12-01")
        #expect(InAppPurchaseCountryPrices.edits(of: change) == ["BRA": .price(lower.customerPrice)])
        #expect(change.blockedReason == nil)
        #expect(try await schedule(["startDate": "2026-12-01"], product: Fixtures.lifetime).result["status"] == "unchanged")
    }

    @Test func anInAppPurchaseKeepsNoPriceAndHasALastDay() async throws {
        let keeps = try await schedule(["startDate": "2026-12-01", "preserveCurrentPrice": false], product: Fixtures.lifetime)
        #expect(keeps.result["status"] == "refused")
        #expect(keeps.result["reason"]?.stringValue?.contains("preserveCurrentPrice") == true)
        #expect(MCPPriceStart.starting("2028-01-01").refusal(today: today)?.contains("2027-12-31") == true)
        #expect(MCPPriceStart.starting("2027-12-31").refusal(today: today) == nil)
        #expect(MCPPriceStart.starting(nil).refusal(today: today) == nil)
    }

    @Test func theToolIsRegistered() {
        #expect(MCPToolbox.standard.tool(named: "propose_price_schedule") != nil)
        #expect(ProposePriceScheduleTool().definition.proposalKind == .prices)
    }
}
#endif
