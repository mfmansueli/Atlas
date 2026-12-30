//
//  PromotedOrderTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

@Suite("Promoted order")
struct PromotedOrderTests {
    private let one = PromotedPurchaseOwner(kind: .subscription, id: "a")
    private let two = PromotedPurchaseOwner(kind: .subscription, id: "b")
    private let three = PromotedPurchaseOwner(kind: .inAppPurchase, id: "c")
    private let four = PromotedPurchaseOwner(kind: .inAppPurchase, id: "d")

    @Test func addedOnesGoLastAndStoppedOnesLeave() {
        #expect(PromotedOrder.natural(current: [one, two], added: [three], stopped: [one]) == [two, three])
        #expect(PromotedOrder.natural(current: [one, two], added: [two], stopped: []) == [one, two], "Turned back on, it's there once")
    }

    @Test func anOrderKeepsUpWithWhatChanged() {
        #expect(PromotedOrder.applying([three, one, two], to: [one, two]) == [one, two], "Taken back")
        #expect(PromotedOrder.applying([two, one], to: [one, two, three]) == [two, three, one], "Added since: after the one before it")
        #expect(PromotedOrder.applying([two, three], to: [four, two, three]) == [four, two, three], "First, when nothing is before it")
        #expect(PromotedOrder.applying(nil, to: [one, two]) == [one, two])
    }

    @Test func movingTakesTheOthersPlace() {
        #expect(PromotedOrder.moving([one, two, three, four], from: 0, to: 2) == [two, three, one, four])
        #expect(PromotedOrder.moving([one, two, three, four], from: 3, to: 0) == [four, one, two, three])
        #expect(PromotedOrder.moving([one, two], from: 0, to: 5) == [one, two])
    }
}
