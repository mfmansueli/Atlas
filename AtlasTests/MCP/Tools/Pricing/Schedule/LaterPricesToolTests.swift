//
//  LaterPricesToolTests.swift
//  Atlas
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `get_prices` and `propose_prices` where App Store Connect has a price
/// for a later day (Japan), a year paid monthly (Brazil) and group prices
/// (Germany).
@MainActor
@Suite("get_prices and propose_prices · later prices")
struct LaterPricesToolTests {
    private typealias Fixtures = MCPPricingFixtures
    private let changes = ChangeQueue()

    private func call(_ tool: some MCPTool, _ arguments: [String: JSONValue]) async throws -> MCPToolOutcome {
        var arguments = arguments
        arguments["appId"] = .string(Fixtures.lumen)
        arguments["productId"] = .string(Fixtures.annual)
        return try await Fixtures.call(tool, arguments, changes: changes, pricing: SamplePricingServices(hasLaterPrices: true))
    }

    private func territory(_ code: String) async throws -> JSONValue {
        let product = try await #require(call(GetPricesTool(), [:]).result["products"]?.arrayValue?.first)
        return try #require(product["territories"]?.arrayValue?.first { $0["territory"]?.stringValue == code })
    }

    @Test func getPricesReturnsThem() async throws {
        let japan = try await territory("JPN")
        #expect(japan["scheduled"]?["startDate"] == "2027-01-05")
        #expect(japan["scheduled"]?["price"] != nil)
        #expect(japan["suggested"] == nil)
        let brazil = try await territory("BRA")
        #expect(brazil["monthlyPlan"] != nil)
        #expect(brazil["price"] == .double(219.9), "The price paid all at once")
        let steps = try #require(try await territory("DEU")["groupPrices"]?.arrayValue)
        #expect(steps.map { $0["fromSeats"] } == [2])
        #expect(steps.first?["price"] != nil)
    }

    @Test func todaysPriceTakesTheScheduledOneAway() async throws {
        let today = try #require(try await territory("JPN")["price"])
        let outcome = try await call(ProposePricesTool(), ["territory": "JPN", "price": today])
        #expect(outcome.result["status"] == "queued")
        let change = try #require(changes.change(id: Fixtures.changeID("JPN")))
        #expect(change.requests.compactMap(ScheduledPriceRemoval.init).count == 1)
        #expect(change.requests.count == 1)
        #expect(try await territory("JPN")["cancelsScheduled"] == true)
    }

    /// The steps have to stay under the price: a lower one says where to
    /// change both.
    @Test func aPriceUnderTheGroupsIsRefused() async throws {
        let step = try #require(try await territory("DEU")["groupPrices"]?.arrayValue?.first?["price"])
        let outcome = try await call(ProposePricesTool(), ["territory": "DEU", "price": step])
        #expect(outcome.result["status"] == "refused")
        let reason = try #require(outcome.result["reason"]?.stringValue)
        #expect(reason.hasPrefix("Groups in Germany pay "), "\(reason)")
        #expect(reason.hasSuffix("Use propose_ways_to_pay."), "\(reason)")
        #expect(changes.changes.isEmpty)
    }

    /// Any other price takes them along, as one unit.
    @Test func theGroupsGoWithANewPrice() async throws {
        let sheet = try Fixtures.sheet(Fixtures.annual)
        let today = try #require(sheet.prices["DEU"]?.current.customerPrice)
        let higher = try #require(sheet.ladders["DEU"]?.points.first { $0.customerPrice > today }?.customerPrice)
        let outcome = try await call(ProposePricesTool(), ["territory": "DEU", "price": MCPPriceValue.json(higher)])
        #expect(outcome.result["status"] == "queued")
        let price = try #require(changes.change(id: Fixtures.changeID("DEU"))?.requests.first.flatMap(SubscriptionPriceCreateRequest.init))
        #expect(price.steps.map(\.fromSeats) == [2])
    }
}
#endif
