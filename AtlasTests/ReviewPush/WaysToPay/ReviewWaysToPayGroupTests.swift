//
//  ReviewWaysToPayGroupTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The line over a subscription's ways to pay in Review & Push: what they
/// do to its prices, whichever of them was queued first.
@Suite("Review & Push · Ways to Pay line")
struct ReviewWaysToPayGroupTests {
    private typealias Fixtures = WaysToPayFixtures

    private let locks = "After this, change its prices in Atlas. App Store Connect can’t."
    private let finishes = "People already paying monthly finish their 12 months."

    private func groupPrices(_ ways: WaysToPay = Fixtures.ways()) throws -> PendingChange {
        try #require(Fixtures.factory(ways).groups(GroupPricesDraft(territoryID: "USA", countries: Fixtures.everySteps)))
    }

    private func group(_ changes: [PendingChange]) -> ReviewChangeGroup {
        ReviewChangeGroup(
            id: "group", title: "Ways to Pay", section: .subscriptionPricing, groupID: Fixtures.yearly.id, note: changes.first?.groupNote, changes: changes
        )
    }

    /// Paying monthly has nothing to say, and is first.
    @Test func whatGroupPricesLockIsSaidAfterAnotherWayToPay() throws {
        let monthly = try #require(Fixtures.factory(Fixtures.ways()).monthly(Fixtures.monthlyDraft))
        #expect(monthly.groupNote == nil)
        #expect(try group([monthly, groupPrices()]).shownNote == locks)
        #expect(group([monthly]).shownNote == nil)
    }

    @Test func eachIsSaidOnce() throws {
        let ways = Fixtures.ways(monthly: Fixtures.plan)
        let stop = try #require(Fixtures.factory(ways).stopMonthly())
        let prices = try groupPrices(ways)
        #expect(group([stop, prices]).shownNote == "\(finishes) \(locks)")
        #expect(group([prices, prices]).shownNote == locks)
    }

    /// "Edit…" opens the day prices start, which a way to pay sets on its
    /// own page.
    @Test func onlyPricesEditTheirSchedule() throws {
        let ways = try group([groupPrices()])
        #expect(!ways.editsSchedule)
        #expect(ways.noteSymbol == "info.circle")
        var price = try groupPrices()
        price.waysToPay = nil
        #expect(group([price]).editsSchedule)
        #expect(group([price]).noteSymbol == "calendar")
    }
}
