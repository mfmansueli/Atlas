//
//  PriceTestChangesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Starting a test, its old prices and ending it, each one item in Review &
/// Push: Apple keeps one scheduled price per country, so they go one after
/// the other.
@Suite("PriceTestChanges")
struct PriceTestChangesTests {
    private typealias Fixtures = PriceTestFixtures

    private func prices(_ change: PendingChange) -> [SubscriptionPriceCreateRequest] {
        change.requests.compactMap(SubscriptionPriceCreateRequest.init)
    }

    // MARK: - Start

    @Test func aStartOnlySetsTheTestPrice() throws {
        let test = Fixtures.test(state: .queued, startedOn: nil)
        let change = PriceTestChanges.start(test, appID: "app", source: .you, at: Fixtures.today)
        #expect(change.id == "pricetest.start.pt-1")
        #expect(PriceTestChanges.reading(change.id)?.kind == .start)
        #expect(change.blockedReason == nil)
        let price = try #require(prices(change).first)
        #expect(change.requests.count == 1)
        #expect(price.pricePointID == "pp-test-DEU")
        #expect(price.startDay == nil)
        // Subscribers who renew pay the lower price.
        #expect(!price.data.attributes.preserveCurrentPrice)
        #expect(change.creation?.fields.count == 1)
        #expect(change.restoreRequests.count == 1)
    }

    @Test func aRaiseKeepsExistingSubscribersOnTheirPrice() throws {
        let test = Fixtures.test(state: .queued, startedOn: nil, countries: [Fixtures.germany(old: "39.99", test: "43.99")])
        let price = try #require(prices(PriceTestChanges.start(test, appID: "app", source: .you)).first)
        #expect(price.data.attributes.preserveCurrentPrice)
    }

    @Test func aMissingPricePointBlocksThePush() {
        var germany = Fixtures.germany()
        germany.testPricePointID = nil
        let change = PriceTestChanges.start(Fixtures.test(state: .queued, startedOn: nil, countries: [germany]), appID: "app", source: .you)
        #expect(change.blockedReason != nil)
        #expect(change.requests.isEmpty)
    }

    /// Without the old price's point there'd be no way back.
    @Test func aMissingOldPointBlocksItToo() {
        var germany = Fixtures.germany()
        germany.oldPricePointID = nil
        let change = PriceTestChanges.start(Fixtures.test(state: .queued, startedOn: nil, countries: [germany]), appID: "app", source: .you)
        #expect(change.blockedReason != nil)
    }

    // MARK: - The way back

    @Test func theOldPricesComeBackOnDay28() throws {
        let test = Fixtures.test()
        let change = PriceTestChanges.comeBack(test, appID: "app", at: Fixtures.today)
        #expect(change.id == "pricetest.return.pt-1")
        #expect(PriceTestChanges.reading(change.id)?.kind == .comeBack)
        let price = try #require(prices(change).first)
        #expect(price.pricePointID == "pp-old-DEU")
        #expect(price.startDay == "2026-12-15")
        // Pushed late, it starts as soon as Apple allows.
        #expect(price.atlas?.startsSoonestOncePassed == true)
        // People who paid the test price keep it: the person chose so.
        #expect(price.data.attributes.preserveCurrentPrice)
        #expect(change.restoreRequests.count == 1)
    }

    @Test func afterARaiseEveryonePaysTheOldPriceAgain() throws {
        let test = Fixtures.test(countries: [Fixtures.germany(old: "39.99", test: "43.99")])
        let price = try #require(prices(PriceTestChanges.comeBack(test, appID: "app")).first)
        #expect(!price.data.attributes.preserveCurrentPrice)
    }

    // MARK: - End

    @Test func endingEarlyBringsTheOldPricesBack() {
        let test = Fixtures.test(countries: [Fixtures.germany(), Fixtures.france])
        let change = PriceTestChanges.end(test, ending: PriceTestEnding(testID: test.id), pricePointID: nil, appID: "app", at: Fixtures.today)
        #expect(change.id == "pricetest.end.pt-1")
        #expect(prices(change).map(\.pricePointID) == ["pp-old-DEU", "pp-old-FRA"])
        #expect(prices(change).allSatisfy { $0.data.attributes.preserveCurrentPrice && $0.startDay == nil && $0.atlas == nil })
    }

    /// The old prices scheduled for day 28 make room for the ones now.
    @Test func endingEarlyReplacesTheScheduledReturn() {
        var germany = Fixtures.germany()
        germany.scheduled = Fixtures.scheduled("pp-old-DEU", in: "DEU", from: "2026-12-15")
        let test = Fixtures.test(countries: [germany], wayBack: .scheduled(day: PricingSampleData.date("2026-12-15")))
        let change = PriceTestChanges.end(test, ending: PriceTestEnding(testID: test.id), pricePointID: nil, appID: "app", at: Fixtures.today)
        #expect(prices(change).map { $0.atlas?.replaces?.id } == ["made-pp-old-DEU"])
    }

    @Test func endingBeforeItStartsTakesTheTestPriceAway() throws {
        var germany = Fixtures.germany()
        germany.scheduled = Fixtures.scheduled("pp-test-DEU", in: "DEU", from: "2026-11-26")
        let test = Fixtures.test(startedOn: PricingSampleData.date("2026-11-26"), countries: [germany])
        let change = PriceTestChanges.end(test, ending: PriceTestEnding(testID: test.id), pricePointID: nil, appID: "app", at: Fixtures.today)
        let removal = try #require(change.requests.first.flatMap(ScheduledPriceRemoval.init))
        #expect(change.requests.count == 1)
        #expect(removal.price.id == "made-pp-test-DEU")
        // Should it start while the change waits, the old price goes instead.
        #expect(removal.whenStarted?.pricePointID == "pp-old-DEU")
        #expect(change.creation?.detail.hasPrefix("The test price never starts") == true)
    }

    @Test func endTestAndSetSetsTheNewPriceInItsCountry() {
        var germany = Fixtures.germany()
        germany.scheduled = Fixtures.scheduled("pp-old-DEU", in: "DEU", from: "2026-12-15")
        let test = Fixtures.test(countries: [germany, Fixtures.france])
        let ending = PriceTestEnding(testID: test.id, territoryID: "DEU", price: 34.99)
        #expect(ending.setsPrice)
        let change = PriceTestChanges.end(test, ending: ending, pricePointID: "pp-new-DEU", appID: "app", at: Fixtures.today)
        #expect(change.blockedReason == nil)
        // France back to its old price; Germany's new one in the return's place.
        #expect(prices(change).map(\.pricePointID) == ["pp-old-FRA", "pp-new-DEU"])
        #expect(prices(change).last?.atlas?.replaces?.id == "made-pp-old-DEU")
        #expect(change.creation?.fields.first?.title == "Germany")
    }

    @Test func endTestAndSetWithoutApplesPointIsBlocked() {
        let test = Fixtures.test()
        let ending = PriceTestEnding(testID: test.id, territoryID: "DEU", price: 34.99)
        #expect(PriceTestChanges.end(test, ending: ending, pricePointID: nil, appID: "app").blockedReason != nil)
    }
}
