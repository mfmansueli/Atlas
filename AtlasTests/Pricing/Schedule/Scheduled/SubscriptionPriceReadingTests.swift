//
//  SubscriptionPriceReadingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which of the prices App Store Connect lists is today's, which one starts
/// later, and which belong to the other plan.
@Suite("Subscription price reading")
struct SubscriptionPriceReadingTests {
    private typealias Fixtures = SubscriptionPricesFixtures

    @Test func todaysPriceIsNeitherKeptNorLater() throws {
        let prices = try LivePricingMapper.currentPrices(Fixtures.sample(), commission: Fixtures.commission, today: Fixtures.today)
        #expect(prices["JPN"]?.customerPrice == 600)
        #expect(prices["JPN"]?.appStoreConnectID == "price-600")
        #expect(prices["BRA"]?.customerPrice == PricingFixtures.money("19.90"))
    }

    /// The kept price comes first or last: the answer has no order.
    @Test(arguments: [false, true])
    func aKeptPriceFromTheSameDayNeverWins(isReversed: Bool) throws {
        var document = try Fixtures.sample()
        if isReversed { document.data.reverse() }
        #expect(SubscriptionPriceReading.current(document.data, today: Fixtures.today)["JPN"]?.id == "now")
    }

    /// Kept for earlier subscribers, yet the only one in effect.
    @Test func aKeptPriceAloneIsTheCurrentOne() throws {
        let document = try Fixtures.document([
            Fixtures.price("kept", "JPN", "500", start: "2026-06-01", preserved: true),
        ], amounts: ["500"])
        #expect(SubscriptionPriceReading.current(document.data, today: Fixtures.today)["JPN"]?.id == "kept")
    }

    @Test func aPriceStartsOnItsDay() throws {
        let document = try Fixtures.sample()
        #expect(SubscriptionPriceReading.current(document.data, today: "2027-01-04")["JPN"]?.id == "now")
        #expect(SubscriptionPriceReading.current(document.data, today: "2027-01-05")["JPN"]?.id == "later")
        #expect(SubscriptionPriceReading.scheduled(document.data, today: "2027-01-05").isEmpty)
    }

    @Test func aLaterPriceIsReadWithWhatAPushNeeds() throws {
        let later = try LivePricingMapper.scheduledPrices(
            Fixtures.sample(), subscriptionID: "monthly", commission: Fixtures.commission, today: Fixtures.today
        )
        #expect(later == ["JPN": Fixtures.scheduled()])
        #expect(later["JPN"]?.text(in: .forCurrency("JPY")) == "¥800 from \(WaysToPayText.shortDay("2027-01-05"))")
    }

    @Test func aMonthlyPaymentIsNeverTheYearlyPrice() throws {
        let document = try Fixtures.sample()
        #expect(SubscriptionPriceReading.current(document.data, plan: .monthly, today: Fixtures.today).mapValues(\.id) == ["JPN": "monthly"])
        let alone = try Fixtures.document([Fixtures.price("monthly", "JPN", "60", plan: "MONTHLY")], amounts: ["60"])
        #expect(LivePricingMapper.currentPrices(alone, commission: Fixtures.commission, today: Fixtures.today).isEmpty)
    }

    /// From before a year could be paid monthly.
    @Test func aPriceWithoutAPlanIsPaidAllAtOnce() throws {
        let document = try Fixtures.document([Fixtures.price("old", "JPN", "600", plan: nil)], amounts: ["600"])
        #expect(LivePricingMapper.currentPrices(document, commission: Fixtures.commission, today: Fixtures.today)["JPN"]?.customerPrice == 600)
    }

    /// A plan Apple adds later is neither.
    @Test func anUnknownPlanIsLeftOut() throws {
        let document = try Fixtures.document([Fixtures.price("new", "JPN", "600", plan: "WEEKLY")], amounts: ["600"])
        #expect(LivePricingMapper.currentPrices(document, commission: Fixtures.commission, today: Fixtures.today).isEmpty)
    }

    @Test func startDaysFollowTodaysPrice() throws {
        #expect(try LivePricingMapper.currentStartDays(Fixtures.sample(), today: Fixtures.today) == ["JPN": "2026-06-01"])
    }

    @Test func groupPricesCountInTodaysAndTheLaterPrice() throws {
        #expect(try SubscriptionPriceReading.groupPriceTerritoryIDs(Fixtures.sample().data, today: Fixtures.today) == ["BRA"])
        let ended = try Fixtures.document([
            Fixtures.price("ended", "JPN", "400", tiers: true), Fixtures.price("now", "JPN", "600", start: "2026-06-01"),
        ], amounts: ["400", "600"])
        #expect(SubscriptionPriceReading.groupPriceTerritoryIDs(ended.data, today: Fixtures.today).isEmpty)
        let later = try Fixtures.document([
            Fixtures.price("now", "JPN", "600"), Fixtures.price("later", "JPN", "800", start: "2027-01-05", tiers: true),
        ], amounts: ["600", "800"])
        #expect(SubscriptionPriceReading.groupPriceTerritoryIDs(later.data, today: Fixtures.today) == ["JPN"])
    }
}
