//
//  MonthlyPlanRuleTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's range for a year paid monthly: 12 payments between the yearly
/// price and 1.5 times it.
@Suite("Monthly plan rule")
struct MonthlyPlanRuleTests {
    private typealias Fixtures = WaysToPayFixtures

    private let yearly = PricingFixtures.money("39.99")
    private let euro = CurrencyFormat.forCurrency("EUR")

    @Test(arguments: [("3.33", false), ("3.34", true), ("3.99", true), ("4.99", true), ("5.00", false)])
    func twelvePaymentsStayInTheRange(price: String, isAllowed: Bool) {
        #expect(MonthlyPlanRule.allows(PricingFixtures.money(price), yearly: yearly) == isAllowed)
    }

    @Test func aPriceOutsideSaysWhichWay() {
        let year = euro.format(yearly)
        #expect(MonthlyPlanRule.problem(PricingFixtures.money("3.99"), yearly: yearly, currency: euro) == nil)
        #expect(MonthlyPlanRule.problem(PricingFixtures.money("2.99"), yearly: yearly, currency: euro)
            == "12 payments come to \(euro.format(PricingFixtures.money("35.88"))), less than the \(year) for a year. Set a higher price.")
        #expect(MonthlyPlanRule.problem(PricingFixtures.money("5.99"), yearly: yearly, currency: euro)
            == "12 payments come to \(euro.format(PricingFixtures.money("71.88"))), over \(MonthlyPlanRule.highestText) times the \(year) for a year. Set a lower price.")
    }

    @Test func theSliderHasOnlyWhatAppleAllows() {
        let points = MonthlyPlanRule.points(in: Fixtures.monthlyLadder("DEU"), yearly: yearly)
        #expect(points.map(\.customerPrice) == ["3.49", "3.99", "4.49", "4.99"].map(PricingFixtures.money))
    }

    /// A tenth of the yearly price.
    @Test func itStartsAtATenth() {
        #expect(MonthlyPlanRule.start(yearly: yearly, in: Fixtures.monthlyLadder("DEU"))?.customerPrice == PricingFixtures.money("3.99"))
        #expect(MonthlyPlanRule.start(yearly: 5800, in: Fixtures.monthlyLadder("JPN"))?.customerPrice == 580)
    }

    @Test func appleLeavesTwoCountriesOut() {
        #expect(Fixtures.ways().monthlyTerritoryIDs == ["DEU", "GBR", "JPN"])
    }
}
