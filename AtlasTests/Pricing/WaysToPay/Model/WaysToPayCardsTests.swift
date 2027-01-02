//
//  WaysToPayCardsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which cards the tab shows, in which order, and what each says it is.
@Suite("Ways to Pay · cards")
struct WaysToPayCardsTests {
    private typealias Fixtures = WaysToPayFixtures

    private func state(_ way: WayToPay, _ ways: WaysToPay, queued: PendingChange? = nil, isEditing: Bool = false) -> WaysToPayCardState {
        .make(way, ways: ways, queued: queued, isEditing: isEditing)
    }

    @Test func offAndOnTheAppStore() {
        #expect(state(.monthly, Fixtures.ways()) == .off)
        #expect(state(.groups, Fixtures.ways()) == .off)
        #expect(state(.monthly, Fixtures.ways(monthly: Fixtures.plan)) == .live)
        #expect(state(.groups, Fixtures.ways(steps: Fixtures.everySteps)) == .live)
    }

    /// What couldn't be read never looks like "off".
    @Test func whatWasntReadSaysSo() {
        let copy = AppleErrorCopy(summary: "Monthly payments didn’t load.", details: nil)
        var ways = Fixtures.ways()
        ways.monthly = .unread(copy)
        ways.groupsFailure = copy
        #expect(state(.monthly, ways) == .unread(copy))
        #expect(state(.groups, ways) == .unread(copy))
    }

    @Test func laterPricesSayTheirDay() {
        var plan = Fixtures.plan
        plan.scheduled["DEU"] = Fixtures.month("DEU", "3.49", startDay: "2027-01-15")
        #expect(state(.monthly, Fixtures.ways(monthly: plan)) == .scheduled(day: "2027-01-15"))
        let next = ["USA": Fixtures.price("USA", "39.99", steps: Fixtures.american, startDay: "2027-01-15")]
        #expect(state(.groups, Fixtures.ways(scheduled: next)) == .scheduled(day: "2027-01-15"))
        // A later price without steps isn't about groups.
        let plain = ["USA": Fixtures.price("USA", "44.99", startDay: "2027-01-15")]
        #expect(state(.groups, Fixtures.ways(scheduled: plain)) == .off)
        #expect(Fixtures.ways(scheduled: plain).plainScheduledTerritoryIDs == ["USA"])
    }

    /// Stopped: its prices are still there, and nobody can choose it.
    @Test func aStoppedPlanIsOff() {
        var plan = Fixtures.plan
        plan.territoryIDs = []
        #expect(state(.monthly, Fixtures.ways(monthly: plan)) == .off)
    }

    @Test func editingAndTheQueueComeFirst() throws {
        let change = try #require(Fixtures.factory(Fixtures.ways()).monthly(Fixtures.monthlyDraft))
        #expect(state(.monthly, Fixtures.ways(), queued: change) == .notPushed(change))
        #expect(state(.monthly, Fixtures.ways(), queued: change, isEditing: true) == .editing)
    }

    // MARK: - Order

    @Test func theCardBeingEditedIsAlone() {
        let order = WaysToPayOrder(isYearly: true, editing: .groups, moving: [.monthly])
        #expect(order.shown == [.groups])
        #expect(!order.isCompact(.groups))
    }

    /// New prices on their way go first; the other card is one line.
    @Test func newPricesGoFirst() {
        let order = WaysToPayOrder(isYearly: true, editing: nil, moving: [.groups])
        #expect(order.shown == [.groups, .monthly])
        #expect(order.isCompact(.monthly))
        #expect(!order.isCompact(.groups))
    }

    @Test func onlyAYearCanBePaidMonthly() {
        #expect(WaysToPayOrder(isYearly: true, editing: nil, moving: []).shown == [.monthly, .groups])
        #expect(WaysToPayOrder(isYearly: false, editing: nil, moving: []).shown == [.groups])
    }

    // MARK: - Words

    @Test func thePillSaysOneThing() {
        #expect(WayToPayPill.changes(on: "2027-01-15").text == "Changes \(WaysToPayText.shortDay("2027-01-15"))")
        #expect(WayToPayPill.live.text == "On the App Store")
        #expect(WayToPayPill.notPushed.text == "Not pushed")
    }

    @Test func seatsReadAsPeopleSayThem() {
        #expect(WaysToPayText.range(from: 2, next: 10) == "2 to 9")
        #expect(WaysToPayText.range(from: 50, next: nil) == "50 or more")
        #expect(WaysToPayText.range(from: 2, next: 3) == "2")
        #expect(WaysToPayText.countries(1) == "1 country")
        #expect(WaysToPayText.ordered(["AUT", "JPN", "DEU"]) == ["DEU", "JPN", "AUT"])
    }

    @Test func oneTimePurchasesHaveNoWaysToPay() {
        var purchase = Fixtures.yearly
        purchase.isInAppPurchase = true
        #expect(PricingProductTab.tabs(for: Fixtures.yearly).prefix(2) == [.pricesByCountry, .waysToPay])
        #expect(!PricingProductTab.tabs(for: purchase).contains(.waysToPay))
    }

    #if DEBUG
    /// Apple's own names go to whoever writes the code.
    @Test func changeTheAppSaysWhatTheCodeNeeds() throws {
        let monthly = WaysToPayAppChange(way: .monthly, product: Fixtures.yearly).request(app: DebugFixtures.lumen)
        let show = try #require(monthly.change)
        #expect(show.contains(".billingPlanType(.monthly)"))
        #expect(show.contains("Xcode 26.5"))
        let groups = WaysToPayAppChange(way: .groups, product: Fixtures.yearly).request(app: DebugFixtures.lumen)
        let seats = try #require(groups.change)
        #expect(seats.contains(".seats(_:)"))
        #expect(seats.contains("Xcode 27.3"))
        #expect(groups.findingID != monthly.findingID)
    }
    #endif
}
