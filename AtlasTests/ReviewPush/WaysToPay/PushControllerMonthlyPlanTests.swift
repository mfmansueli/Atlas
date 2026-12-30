//
//  PushControllerMonthlyPlanTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Paying monthly for 12 months on its way to App Store Connect.
@MainActor
@Suite("PushController monthly payments")
struct PushControllerMonthlyPlanTests {
    private typealias Fixtures = WaysToPayFixtures

    private let queue = ChangeQueue()
    private let history = PushHistory()
    /// 9 in the evening of the 29th in GMT: tomorrow is the 30th.
    private let today = Date(timeIntervalSince1970: 1_798_578_000)
    private let everywhere = ["DEU", "GBR", "JPN"]

    private func controller(_ transport: WaysToPayTransport) -> PushController {
        let today = today
        return PushController(queue: queue, history: history, transport: transport, now: { today })
    }

    private func push(_ change: PendingChange, _ push: PushController) async {
        queue.upsert(change)
        push.push(queue.changes)
        await push.waitUntilFinished()
    }

    private func setUp() throws -> PendingChange {
        try #require(Fixtures.factory(Fixtures.ways()).monthly(Fixtures.monthlyDraft))
    }

    /// On the App Store everywhere Apple allows, with these prices.
    private func live(scheduled: [String: String] = [:], refusedPoints: Set<String> = []) -> WaysToPayTransport {
        WaysToPayTransport(
            offered: everywhere, scheduled: scheduled, refusedPoints: refusedPoints,
            current: [.monthly: ["DEU": "month-DEU", "GBR": "month-GBR", "JPN": "month-JPN"]]
        )
    }

    // MARK: - Setting it up

    @Test func whereItsOfferedGoesFirst() async throws {
        let transport = WaysToPayTransport()
        let push = controller(transport)
        try await self.push(setUp(), push)

        #expect(push.title == "1 pushed")
        #expect(transport.log.first == "OFFER DEU,GBR,JPN")
        #expect(Set(transport.taken.map(\.pricePointID)) == ["m-DEU-3.99", "m-GBR-3.49", "m-JPN-580"])
        // Apple never sees what only the push reads.
        #expect(transport.taken.allSatisfy { $0.plan == .monthly && $0.atlas == nil })
    }

    /// One country refused: a second try sends that one alone.
    @Test func aRetryMakesNothingTwice() async throws {
        let transport = WaysToPayTransport(refusedPoints: ["m-JPN-580"])
        let push = controller(transport)
        try await self.push(setUp(), push)
        #expect(push.title == "0 pushed · 1 failed")
        #expect(queue.changes.count == 1)

        transport.acceptEverything()
        push.retryFailed()
        await push.waitUntilFinished()
        #expect(push.title == "1 pushed")
        #expect(transport.log.count { $0.hasPrefix("OFFER") } == 1)
        #expect(transport.taken.map(\.territoryID).sorted() == everywhere)
    }

    /// Apple made the first write and its answer got lost: what's there is
    /// updated, never made again.
    @Test func aLostAnswerIsPickedUp() async throws {
        let transport = WaysToPayTransport(losesFirstAnswer: true)
        let push = controller(transport)
        try await self.push(setUp(), push)
        try await self.push(setUp(), push)

        #expect(push.title == "1 pushed")
        #expect(transport.offered == everywhere)
        #expect(transport.taken.map(\.territoryID).sorted() == everywhere)
    }

    /// Undo stops offering it: Apple can't delete where it's offered.
    @Test func theUndoStopsOfferingIt() async throws {
        let transport = WaysToPayTransport()
        try await push(setUp(), controller(transport))
        let pushed = try #require(history.lastRecord(for: Fixtures.appID)?.pushed.first)
        let undo = try #require(pushed.restoring())
        await push(undo, controller(transport))

        #expect(transport.offered == [])
        #expect(transport.log.last == "UPDATE ")
    }

    // MARK: - Changing it

    @Test func aNewPriceTakesTheLaterOnesPlace() async throws {
        var plan = Fixtures.plan
        plan.scheduled["DEU"] = Fixtures.month("DEU", "3.49", startDay: "2027-02-01", prefix: "later")
        var draft = Fixtures.monthlyDraft
        draft.prices["DEU"] = Fixtures.monthPoint("DEU", "4.49")
        draft.startDay = "2027-01-15"
        let change = try #require(Fixtures.factory(Fixtures.ways(monthly: plan)).monthly(draft))
        let transport = live(scheduled: ["MONTHLY.DEU": "later-DEU"])
        let push = controller(transport)
        await self.push(change, push)

        #expect(push.title == "1 pushed")
        #expect(transport.log == ["DELETE later-DEU", "POST m-DEU-4.49 2027-01-15"])
    }

    @Test func aRefusedPricePutsTheLaterOneBack() async throws {
        var plan = Fixtures.plan
        plan.scheduled["DEU"] = Fixtures.month("DEU", "3.49", startDay: "2027-02-01", prefix: "later")
        var draft = Fixtures.monthlyDraft
        draft.prices["DEU"] = Fixtures.monthPoint("DEU", "4.49")
        draft.startDay = "2027-01-15"
        let change = try #require(Fixtures.factory(Fixtures.ways(monthly: plan)).monthly(draft))
        let transport = live(scheduled: ["MONTHLY.DEU": "later-DEU"], refusedPoints: ["m-DEU-4.49"])
        let push = controller(transport)
        await self.push(change, push)

        #expect(push.title == "0 pushed · 1 failed")
        #expect(transport.log.last == "POST m-DEU-3.49 2027-02-01")
        #expect(transport.taken.map(\.plan) == [.monthly])
    }

    @Test func stoppingLeavesNoCountry() async throws {
        let change = try #require(Fixtures.factory(Fixtures.ways(monthly: Fixtures.plan)).stopMonthly())
        let transport = live()
        let push = controller(transport)
        await self.push(change, push)

        #expect(push.title == "1 pushed")
        #expect(transport.log == ["UPDATE "])
        #expect(transport.offered == [])
    }

    // MARK: - Changed in App Store Connect meanwhile

    @Test func otherCountriesStopIt() async throws {
        let change = try #require(Fixtures.factory(Fixtures.ways(monthly: Fixtures.plan)).stopMonthly())
        let transport = WaysToPayTransport(offered: ["DEU"])
        let push = controller(transport)
        await self.push(change, push)

        #expect(transport.log.isEmpty)
        #expect(push.items.first?.status == .failed(WaysToPayStop.countriesChanged.errorDescription ?? ""))
    }

    @Test func anotherPriceStopsIt() async throws {
        var draft = Fixtures.monthlyDraft
        draft.prices["DEU"] = Fixtures.monthPoint("DEU", "4.49")
        draft.startDay = "2027-01-15"
        let change = try #require(Fixtures.factory(Fixtures.ways(monthly: Fixtures.plan)).monthly(draft))
        let transport = WaysToPayTransport(offered: everywhere, current: [.monthly: ["DEU": "someone-elses"]])
        let push = controller(transport)
        await self.push(change, push)

        #expect(transport.log.isEmpty)
        #expect(
            push.items.first?.status == .failed("The price in Germany changed since Pricing read it. Refresh Pricing, then set this again.")
        )
    }
}
