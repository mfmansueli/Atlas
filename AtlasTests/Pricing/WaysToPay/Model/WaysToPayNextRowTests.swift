//
//  WaysToPayNextRowTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The table that compares today's prices with the ones on their way.
@Suite("Ways to Pay · new prices beside today's")
struct WaysToPayNextRowTests {
    private typealias Fixtures = WaysToPayFixtures

    private let dollar = CurrencyFormat.forCurrency("USD")
    private let first = PricingFixtures.money("39.99")

    @Test func everyStepSaysWhatItChanges() {
        let next = Fixtures.steps("USA", [(2, "34.99"), (10, "31.99")])
        let rows = WaysToPayNextRow.groups(today: Fixtures.american, next: next, first: first, nextFirst: first)
        #expect(rows.map(\.title) == ["The first", "2 to 9", "10 or more"])
        #expect(rows.map { $0.changeText(dollar) } == ["Same", "−$1.00", "Same"])
    }

    /// A step only one set has is compared with what those seats pay in the
    /// other.
    @Test func aStepThatStartsIsComparedWithTheOneBefore() {
        let next = Fixtures.steps("USA", [(2, "35.99"), (10, "31.99"), (50, "27.99")])
        let rows = WaysToPayNextRow.groups(today: Fixtures.american, next: next, first: first, nextFirst: first)
        #expect(rows.last?.title == "50 or more")
        #expect(rows.last?.today == PricingFixtures.money("31.99"))
        #expect(rows.last?.changeText(dollar) == "−$4.00")
    }

    @Test func withoutStepsEverySeatPaysTheFirstPrice() {
        let rows = WaysToPayNextRow.groups(today: Fixtures.american, next: [], first: first, nextFirst: first)
        #expect(rows.map(\.next) == [first, first, first])
        #expect(rows.map { $0.changeText(dollar) } == ["Same", "+$4.00", "+$8.00"])
    }

    @Test func monthlyRowsAreCountriesBiggestFirst() {
        let rows = WaysToPayNextRow.monthly(
            today: ["DEU": PricingFixtures.money("3.99")], next: ["JPN": 580, "DEU": PricingFixtures.money("3.49")]
        )
        #expect(rows.map(\.title) == ["Germany", "Japan"])
        #expect(rows.last?.changeText(CurrencyFormat.forCurrency("JPY")) == "New")
    }
}
