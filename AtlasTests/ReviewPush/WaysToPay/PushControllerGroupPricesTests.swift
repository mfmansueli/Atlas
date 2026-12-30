//
//  PushControllerGroupPricesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Lower prices for groups on their way to App Store Connect: a price and
/// its steps are one, taken away and put back together.
@MainActor
@Suite("PushController group prices")
struct PushControllerGroupPricesTests {
    private typealias Fixtures = WaysToPayFixtures

    private let queue = ChangeQueue()
    private let history = PushHistory()
    private let today = Date(timeIntervalSince1970: 1_798_578_000)

    private func controller(_ transport: WaysToPayTransport) -> PushController {
        let today = today
        return PushController(queue: queue, history: history, transport: transport, now: { today })
    }

    private func push(_ change: PendingChange, _ push: PushController) async {
        queue.upsert(change)
        push.push(queue.changes)
        await push.waitUntilFinished()
    }

    private func transport(scheduled: [String: String] = [:], refusedPoints: Set<String> = []) -> WaysToPayTransport {
        let current = Fixtures.yearlyPrices.keys.reduce(into: [:]) { $0[$1] = "now-\($1)" }
        return WaysToPayTransport(scheduled: scheduled, refusedPoints: refusedPoints, current: [.upfront: current])
    }

    /// New steps in the United States from January 15, over others that
    /// wait for February 1.
    private func replacing() throws -> PendingChange {
        let scheduled = ["USA": Fixtures.price("USA", "39.99", steps: Fixtures.american, startDay: "2027-02-01", prefix: "next")]
        let ways = Fixtures.ways(steps: Fixtures.everySteps, scheduled: scheduled)
        let next = Fixtures.steps("USA", [(2, "34.99"), (10, "29.99")])
        return try #require(Fixtures.factory(ways).groups(GroupPricesDraft(territoryID: "USA", countries: ["USA": next], startDay: "2027-01-15")))
    }

    @Test func eachPriceGoesWithItsSteps() async throws {
        let change = try #require(Fixtures.factory(Fixtures.ways()).groups(GroupPricesDraft(territoryID: "USA", countries: Fixtures.everySteps)))
        let transport = transport()
        let push = controller(transport)
        await self.push(change, push)

        #expect(push.title == "1 pushed")
        #expect(transport.taken.map(\.territoryID).sorted() == ["DEU", "GBR", "JPN", "SGP", "USA"])
        #expect(transport.taken.allSatisfy { $0.included?.map(\.attributes.minQuantity) == [2, 10] && $0.atlas == nil })
        #expect(transport.taken.allSatisfy { $0.startDay == WaysToPayTransport.earliest })
        // One read stands for every country.
        #expect(transport.fetched.count { $0.contains("/prices?") } == 1)
    }

    @Test func aRetryMakesNothingTwice() async throws {
        let change = try #require(Fixtures.factory(Fixtures.ways()).groups(GroupPricesDraft(territoryID: "USA", countries: Fixtures.everySteps)))
        let transport = transport(refusedPoints: ["GBR-34.99"])
        let push = controller(transport)
        await self.push(change, push)
        #expect(push.title == "0 pushed · 1 failed")

        transport.acceptEverything()
        await self.push(change, push)
        #expect(push.title == "1 pushed")
        #expect(transport.taken.map(\.territoryID).sorted() == ["DEU", "GBR", "JPN", "SGP", "USA"])
    }

    @Test func newStepsTakeTheScheduledOnesPlace() async throws {
        let transport = transport(scheduled: ["UPFRONT.USA": "next-USA"])
        let push = controller(transport)
        try await self.push(replacing(), push)

        #expect(push.title == "1 pushed")
        #expect(transport.log == ["DELETE next-USA", "POST USA-39.99 2027-01-15"])
        let steps = transport.taken.first?.included?.map(\.relationships.subscriptionPricePoint.data.id)
        #expect(steps == ["USA-34.99", "USA-29.99"])
    }

    /// Apple refuses the new one: the old price comes back with its steps.
    @Test func aRefusalPutsTheScheduledStepsBack() async throws {
        let transport = transport(scheduled: ["UPFRONT.USA": "next-USA"], refusedPoints: ["USA-34.99"])
        let push = controller(transport)
        try await self.push(replacing(), push)
        #expect(push.title == "0 pushed · 1 failed")
        #expect(transport.log == ["DELETE next-USA", "POST USA-39.99 2027-01-15", "POST USA-39.99 2027-02-01"])
        #expect(transport.taken.last?.included?.map(\.relationships.subscriptionPricePoint.data.id) == ["USA-35.99", "USA-31.99"])

        // The one put back has another ID: a second try takes that one away.
        transport.acceptEverything()
        try await self.push(replacing(), push)
        #expect(push.title == "1 pushed")
        #expect(transport.log.suffix(2) == ["DELETE made-USA-39.99", "POST USA-39.99 2027-01-15"])
    }

    @Test func theUndoBringsTheOldStepsBack() async throws {
        let transport = transport(scheduled: ["UPFRONT.USA": "next-USA"])
        try await push(replacing(), controller(transport))
        let pushed = try #require(history.lastRecord(for: Fixtures.appID)?.pushed.first)
        let undo = try #require(pushed.restoring())
        await push(undo, controller(transport))

        #expect(transport.log.suffix(2) == ["DELETE made-USA-39.99", "POST USA-39.99 2027-02-01"])
        #expect(transport.taken.last?.included?.map(\.relationships.subscriptionPricePoint.data.id) == ["USA-35.99", "USA-31.99"])
    }

    @Test func cancellingTheChangeDeletesItAndKeepsTodaysPrices() async throws {
        let scheduled = ["USA": Fixtures.price("USA", "39.99", steps: Fixtures.american, startDay: "2027-02-01", prefix: "next")]
        let change = try #require(Fixtures.factory(Fixtures.ways(steps: Fixtures.everySteps, scheduled: scheduled)).cancelGroups())
        let transport = transport(scheduled: ["UPFRONT.USA": "next-USA"])
        let push = controller(transport)
        await self.push(change, push)

        #expect(push.title == "1 pushed")
        #expect(transport.log == ["DELETE next-USA"])
    }

    /// Somebody scheduled another price in App Store Connect meanwhile.
    @Test func aPriceItDoesntKnowStopsIt() async throws {
        let transport = transport(scheduled: ["UPFRONT.USA": "someone-elses"])
        let push = controller(transport)
        try await self.push(replacing(), push)

        #expect(transport.log.isEmpty)
        #expect(
            push.items.first?.status
                == .failed("The price in the United States changed since Pricing read it. Refresh Pricing, then set this again.")
        )
    }
}
