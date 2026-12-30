//
//  PromotedPurchaseQueueTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

@MainActor
@Suite("Promoted purchase queue")
struct PromotedPurchaseQueueTests {
    private typealias Data = PromotedTestData
    private typealias Builder = PromotedPurchaseChangeBuilder

    private let changes = ChangeQueue()
    private var queue: PromotedPurchaseQueue { PromotedPurchaseQueue(appID: "app1", queue: changes) }
    private let current = [PromotedTestData.annual, PromotedTestData.lifetime]

    private func add(_ owner: PromotedPurchaseOwner) {
        queue.put(Builder.add(Data.purchase(owner), picture: Data.file("\(owner.id).png"), appID: "app1"))
    }

    @Test func theOldOrderTakesTheChangeBack() {
        queue.setOrder([Data.lifetime, Data.annual], current: current, names: Data.name)
        #expect(queue.waiting.order == [Data.lifetime, Data.annual])
        queue.setOrder(current, current: current, names: Data.name)
        #expect(queue.waiting.order == nil)
        #expect(changes.changes.isEmpty)
    }

    @Test func theOrderFollowsWhatIsAddedAndTakenBack() {
        add(Data.monthly)
        queue.setOrder([Data.monthly, Data.annual, Data.lifetime], current: current, names: Data.name)
        #expect(queue.order(current: current) == [Data.monthly, Data.annual, Data.lifetime])
        queue.discard(.add, Data.monthly)
        queue.reconcileOrder(current: current, names: Data.name)
        #expect(queue.waiting.order == nil, "Without it, it's App Store Connect's order")
    }

    @Test func aStoppedOneLeavesTheOrder() {
        let all = current + [Data.monthly]
        queue.setOrder([Data.monthly, Data.annual, Data.lifetime], current: all, names: Data.name)
        queue.put(Builder.stop(Data.purchase(Data.lifetime), promotionID: "p", appName: "Lumen", appID: "app1"))
        queue.reconcileOrder(current: all, names: Data.name)
        #expect(queue.waiting.order == [Data.monthly, Data.annual])
    }

    @Test func proposalsChangeNothingUntilAccepted() {
        let source = ChangeSource.assistant(client: "Claude Code")
        queue.put(Builder.proposed(
            Builder.add(Data.purchase(Data.monthly), picture: Data.file(), appID: "app1", source: source), why: "Why.", layers: nil
        ))
        #expect(queue.waiting.added.isEmpty)
        #expect(queue.waiting.proposals.count == 1)
        // The person does the same by hand: theirs takes its place.
        add(Data.monthly)
        #expect(queue.waiting.added == [Data.monthly])
        #expect(queue.waiting.proposals.isEmpty)
        #expect(changes.changes.first?.alternative == nil)
    }

    @Test func whatAppStoreConnectSettledGoes() {
        add(Data.annual)
        queue.put(Builder.add(Data.purchase(Data.lifetime), picture: nil, appID: "app1"))
        queue.put(Builder.stop(Data.purchase(Data.monthly), promotionID: "gone", appName: "Lumen", appID: "app1"))
        queue.dropSettled(Data.live(current))
        #expect(queue.waiting.added == [Data.annual], "Its picture isn't up yet")
        #expect(queue.waiting.stopped.isEmpty)
    }

    @Test func undoPutsEverythingBack() {
        add(Data.monthly)
        let before = queue.snapshot
        queue.discard(.add, Data.monthly)
        queue.put(Builder.stop(Data.purchase(Data.annual), promotionID: "p", appName: "Lumen", appID: "app1"))
        queue.restore(before)
        #expect(queue.waiting.added == [Data.monthly])
        #expect(queue.waiting.stopped.isEmpty)
    }
}
