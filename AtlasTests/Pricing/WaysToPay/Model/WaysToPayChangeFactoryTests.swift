//
//  WaysToPayChangeFactoryTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What Ways to Pay queues: one change per way to pay, with Apple's writes
/// in the order it takes them.
@Suite("Ways to Pay · changes")
struct WaysToPayChangeFactoryTests {
    private typealias Fixtures = WaysToPayFixtures

    private func availability(_ change: PendingChange) throws -> MonthlyPlanAvailability {
        try #require(change.requests.first.flatMap(MonthlyPlanAvailability.init))
    }

    // MARK: - Paying monthly

    /// Apple refuses a monthly price before the country's availability.
    @Test func whereItsOfferedGoesBeforeItsPrices() throws {
        let change = try #require(Fixtures.factory(Fixtures.ways()).monthly(Fixtures.monthlyDraft))
        let availability = try availability(change)
        #expect(availability.territoryIDs == ["DEU", "GBR", "JPN"])
        #expect(availability.isEverywhere)
        #expect(availability.availabilityID == nil)
        let creates = Fixtures.creates(change)
        #expect(change.requests.count == 4)
        #expect(creates.map(\.territoryID) == ["DEU", "GBR", "JPN"])
        #expect(creates.allSatisfy { $0.plan == .monthly && $0.startDay == nil })
        #expect(creates.first?.pricePointID == "m-DEU-3.99")
        #expect(change.id == "waysToPay.year.monthly")
        #expect(change.oldValue == "Off")
        #expect(change.newValue == "3,99 € a month in Germany, 3 countries")
        #expect(change.creation?.detail == "Offer it monthly for 12 months in 3 countries, 3,99 € a month in Germany")
        #expect(change.creation?.fields.map(\.title) == ["Germany", "Japan", "United Kingdom"])
    }

    /// Undo stops offering it: there's nothing older to put back.
    @Test func undoingTheFirstOfferStopsIt() throws {
        let change = try #require(Fixtures.factory(Fixtures.ways()).monthly(Fixtures.monthlyDraft))
        let restore = try #require(change.restoreRequests.first.flatMap(MonthlyPlanAvailability.init))
        #expect(change.restoreRequests.count == 1)
        #expect(restore.territoryIDs.isEmpty)
        #expect(!restore.isEverywhere)
        #expect(restore.was == nil)
    }

    @Test func aNewPriceTouchesOnlyWhatChanges() throws {
        var draft = Fixtures.monthlyDraft
        draft.prices["DEU"] = Fixtures.monthPoint("DEU", "4.49")
        draft.startDay = "2027-01-15"
        let change = try #require(Fixtures.factory(Fixtures.ways(monthly: Fixtures.plan)).monthly(draft))
        let creates = Fixtures.creates(change)
        #expect(change.requests.count == 1)
        #expect(creates.first?.territoryID == "DEU")
        #expect(creates.first?.startDay == "2027-01-15")
        #expect(creates.first?.atlas?.current == "month-DEU")
        #expect(change.creation?.detail == "Monthly prices change on \(WaysToPayText.longDay("2027-01-15")), 4,49 € a month in Germany")
        #expect(change.restoreRequests.compactMap(SubscriptionPriceCreateRequest.init).map(\.pricePointID) == ["m-DEU-3.99"])
    }

    /// Apple keeps one later price per country: the new one takes its place.
    @Test func aLaterPriceIsReplaced() throws {
        var plan = Fixtures.plan
        plan.scheduled["DEU"] = Fixtures.month("DEU", "3.49", startDay: "2027-01-15", prefix: "later")
        let change = try #require(Fixtures.factory(Fixtures.ways(monthly: plan)).monthly(Fixtures.monthlyDraft))
        let create = try #require(Fixtures.creates(change).first)
        #expect(Fixtures.creates(change).count == 1)
        #expect(create.atlas?.replaces?.id == "later-DEU")
        #expect(create.atlas?.replaces?.plan == .monthly)
    }

    @Test func fewerCountriesOnlyMoveWhereItsOffered() throws {
        var draft = Fixtures.monthlyDraft
        draft.prices["JPN"] = nil
        draft.isEverywhere = false
        let change = try #require(Fixtures.factory(Fixtures.ways(monthly: Fixtures.plan)).monthly(draft))
        let availability = try availability(change)
        #expect(change.requests.count == 1)
        #expect(availability.availabilityID == "av2")
        #expect(availability.territoryIDs == ["DEU", "GBR"])
        #expect(availability.was == ["DEU", "GBR", "JPN"])
        #expect(change.creation?.detail == "Offer it monthly in 2 countries instead of 3")
        let restore = try #require(change.restoreRequests.first.flatMap(MonthlyPlanAvailability.init))
        #expect(restore.territoryIDs == ["DEU", "GBR", "JPN"])
        #expect(restore.isEverywhere)
    }

    @Test func whatsThereAlreadyIsNoChange() {
        #expect(Fixtures.factory(Fixtures.ways(monthly: Fixtures.plan)).monthly(Fixtures.monthlyDraft) == nil)
    }

    /// Apple has no way to delete it: none of the countries stay.
    @Test func stoppingTakesEveryCountryAway() throws {
        let factory = Fixtures.factory(Fixtures.ways(monthly: Fixtures.plan))
        let change = try #require(factory.stopMonthly())
        #expect(try availability(change).territoryIDs.isEmpty)
        #expect(change.newValue == "Not offered")
        #expect(change.groupNote == "People already paying monthly finish their 12 months.")
        #expect(change.waysToPay == .stopMonthly)
        #expect(Fixtures.factory(Fixtures.ways()).stopMonthly() == nil)
    }

    @Test func cancelingTakesTheLaterPricesAway() throws {
        var plan = Fixtures.plan
        plan.scheduled["DEU"] = Fixtures.month("DEU", "3.49", startDay: "2027-01-15", prefix: "later")
        let change = try #require(Fixtures.factory(Fixtures.ways(monthly: plan)).cancelMonthly())
        let removal = try #require(change.requests.first.flatMap(ScheduledPriceRemoval.init))
        #expect(removal.price.id == "later-DEU")
        #expect(change.oldValue == "New prices from \(WaysToPayText.shortDay("2027-01-15"))")
        #expect(change.newValue == "Today’s prices stay")
        let restore = try #require(change.restoreRequests.first.flatMap(SubscriptionPriceCreateRequest.init))
        #expect(restore.plan == .monthly)
        #expect(restore.startDay == "2027-01-15")
    }

    // MARK: - Groups

    /// Apple takes a price and its steps as one: every country gets its
    /// price of today again.
    @Test func everyCountrySendsItsPriceWithItsSteps() throws {
        let change = try #require(Fixtures.factory(Fixtures.ways()).groups(GroupPricesDraft(territoryID: "USA", countries: Fixtures.everySteps)))
        let creates = Fixtures.creates(change)
        #expect(creates.map(\.territoryID) == ["DEU", "GBR", "JPN", "SGP", "USA"])
        #expect(creates.last?.pricePointID == "USA-39.99")
        #expect(creates.last?.steps == Fixtures.american)
        #expect(creates.allSatisfy { $0.plan == .upfront && !$0.data.attributes.preserveCurrentPrice })
        #expect(change.oldValue == "Every seat costs the same")
        #expect(change.newValue == "Lower from 2 and 10 seats")
        #expect(change.creation?.detail == "Lower prices from 2 and 10 seats")
        #expect(change.groupNote == "After this, change its prices in Atlas. App Store Connect can’t.")
        let restored = change.restoreRequests.compactMap(SubscriptionPriceCreateRequest.init).flatMap(\.steps)
        #expect(restored.isEmpty)
    }

    @Test func newStepsForADayTakeTheScheduledOnesPlace() throws {
        let scheduled = ["USA": Fixtures.price("USA", "39.99", steps: Fixtures.american, startDay: "2027-02-01", prefix: "next")]
        let ways = Fixtures.ways(steps: Fixtures.everySteps, scheduled: scheduled)
        let next = Fixtures.steps("USA", [(2, "34.99"), (10, "29.99")])
        let change = try #require(Fixtures.factory(ways).groups(GroupPricesDraft(territoryID: "USA", countries: ["USA": next], startDay: "2027-01-15")))
        let create = try #require(Fixtures.creates(change).first)
        #expect(create.startDay == "2027-01-15")
        #expect(create.atlas?.replaces?.id == "next-USA")
        #expect(create.atlas?.replaces?.steps == Fixtures.american)
        #expect(create.atlas?.current == "now-USA")
        #expect(change.creation?.detail == "Group prices change on \(WaysToPayText.longDay("2027-01-15")). The first seat stays the same.")
        #expect(change.creation?.fields.map(\.newValue) == ["$34.99", "$29.99"])
    }

    @Test func removingEveryStepUnlocksAppStoreConnect() throws {
        let ways = Fixtures.ways(steps: Fixtures.everySteps)
        let none = Fixtures.everySteps.mapValues { _ in [GroupPriceStep]() }
        let change = try #require(Fixtures.factory(ways).groups(GroupPricesDraft(territoryID: "USA", countries: none, startDay: "2027-01-01")))
        #expect(Fixtures.creates(change).allSatisfy { $0.steps.isEmpty && $0.included == nil })
        #expect(change.groupNote == "Once this starts everywhere, App Store Connect can change its prices again.")
        #expect(change.creation?.fields.map(\.newValue) == ["Removed", "Removed"])
        #expect(change.waysToPay?.groups?.isRemoval == true)
        // Nobody pays less, so people can keep what they pay.
        #expect(Fixtures.creates(change).count(where: \.data.attributes.preserveCurrentPrice) == 5)
    }

    @Test func peopleKeepTheirPriceOnlyWhenNobodyPaysLess() {
        let first = Fixtures.money("39.99")
        let lower = Fixtures.steps("USA", [(2, "34.99"), (10, "31.99")])
        let mixed = Fixtures.steps("USA", [(2, "37.99"), (10, "29.99")])
        typealias Factory = WaysToPayChangeFactory
        #expect(!Factory.keepsPrices(from: [], to: Fixtures.american, first: first))
        #expect(!Factory.keepsPrices(from: Fixtures.american, to: lower, first: first))
        #expect(!Factory.keepsPrices(from: Fixtures.american, to: mixed, first: first))
        #expect(!Factory.keepsPrices(from: Fixtures.american, to: Fixtures.american, first: first))
        #expect(Factory.keepsPrices(from: lower, to: Fixtures.american, first: first))
        #expect(Factory.keepsPrices(from: Fixtures.american, to: [], first: first))
    }

    @Test func whatGroupsPayAlreadyIsNoChange() {
        let ways = Fixtures.ways(steps: Fixtures.everySteps)
        #expect(Fixtures.factory(ways).groups(GroupPricesDraft(territoryID: "USA", countries: Fixtures.everySteps)) == nil)
        #expect(Fixtures.factory(ways).cancelGroups() == nil)
    }

    // MARK: - Both

    /// The note is about the new prices, not about the ones an undo brings
    /// back.
    @Test func anUndoDropsTheNote() throws {
        let change = try #require(Fixtures.factory(Fixtures.ways()).groups(GroupPricesDraft(territoryID: "USA", countries: Fixtures.everySteps)))
        let undo = try #require(change.restoring())
        #expect(undo.groupNote == nil)
        #expect(undo.waysToPay == nil)
        #expect(undo.newValue == "Every seat costs the same")
    }

    /// A queued change opens again as it was set, also after Atlas quit.
    @Test func theDraftIsKeptWithTheChange() throws {
        let change = try #require(Fixtures.factory(Fixtures.ways()).monthly(Fixtures.monthlyDraft))
        let kept = try JSONDecoder().decode(PendingChange.self, from: JSONEncoder().encode(change))
        #expect(kept.waysToPay?.monthly == Fixtures.monthlyDraft)
        #expect(kept.requests == change.requests)
    }
}
