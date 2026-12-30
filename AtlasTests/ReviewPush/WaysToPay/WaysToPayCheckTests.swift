//
//  WaysToPayCheckTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The one read before a change to how people pay.
@Suite("Ways to Pay check")
struct WaysToPayCheckTests {
    private typealias Fixtures = WaysToPayFixtures

    private func change(scheduled: [String: WaysToPayPrice] = [:]) throws -> PendingChange {
        let ways = Fixtures.ways(steps: Fixtures.everySteps, scheduled: scheduled)
        let next = Fixtures.steps("USA", [(2, "34.99"), (10, "29.99")])
        return try #require(Fixtures.factory(ways).groups(GroupPricesDraft(territoryID: "USA", countries: ["USA": next], startDay: "2027-01-15")))
    }

    private func prices(_ list: [(id: String, start: String?)]) throws -> [SubscriptionPriceReading.Price] {
        let resources = list.map { price in
            """
            {"type":"subscriptionPrices","id":"\(price.id)",
             "attributes":{"startDate":\(price.start.map { "\"\($0)\"" } ?? "null"),"preserved":false,"planType":"UPFRONT"},
             "relationships":{"territory":{"data":{"type":"territories","id":"USA"}}}}
            """
        }
        return try JSONDecoder().decode([SubscriptionPriceReading.Price].self, from: Data("[\(resources.joined(separator: ","))]".utf8))
    }

    private func changed(_ change: PendingChange, _ list: [(id: String, start: String?)], putBack: [String: String] = [:]) throws -> [String] {
        try #require(WaysToPayCheck(change)).changedTerritoryIDs(in: prices(list), putBack: putBack, today: "2026-12-29")
    }

    @Test func thePriceItKnewIsFine() throws {
        #expect(try changed(change(), [("now-USA", nil)]).isEmpty)
        #expect(try changed(change(), [("other", nil)]) == ["USA"])
        #expect(try changed(change(), []) == ["USA"])
    }

    /// A later price it doesn't know would be written over.
    @Test func aLaterPriceHasToBeTheOneItReplaces() throws {
        #expect(try changed(change(), [("now-USA", nil), ("new", "2027-02-01")]) == ["USA"])
        let known = ["USA": Fixtures.price("USA", "39.99", steps: Fixtures.american, startDay: "2027-02-01", prefix: "next")]
        #expect(try changed(change(scheduled: known), [("now-USA", nil), ("next-USA", "2027-02-01")]).isEmpty)
        // Gone since: there's nothing to make room for.
        #expect(try changed(change(scheduled: known), [("now-USA", nil)]).isEmpty)
    }

    /// One an earlier try put back has another ID.
    @Test func aPutBackPriceIsItsOwn() throws {
        let known = ["USA": Fixtures.price("USA", "39.99", steps: Fixtures.american, startDay: "2027-02-01", prefix: "next")]
        let list: [(id: String, start: String?)] = [("now-USA", nil), ("made-again", "2027-02-01")]
        #expect(try changed(change(scheduled: known), list) == ["USA"])
        #expect(try changed(change(scheduled: known), list, putBack: ["USA": "made-again"]).isEmpty)
    }

    /// The first offer has nothing to compare with, and an undo doesn't ask.
    @Test func theFirstOfferAndAnUndoHaveNoCheck() throws {
        #expect(try WaysToPayCheck(#require(Fixtures.factory(Fixtures.ways()).monthly(Fixtures.monthlyDraft))) == nil)
        #expect(try WaysToPayCheck(#require(change().restoring())) == nil)
    }

    @Test func theStopNamesTheCountries() {
        #expect(
            WaysToPayStop.pricesChanged(territoryIDs: ["DEU", "GBR", "JPN"]).errorDescription
                == "Prices changed in Germany and 2 more since Pricing read them. Refresh Pricing, then set this again."
        )
    }
}
