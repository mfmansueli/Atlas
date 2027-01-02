//
//  GroupPriceExampleTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// "12 seats cost $423.88 a year": every seat pays its own step's price.
@Suite("Group price example")
struct GroupPriceExampleTests {
    private let first = PricingFixtures.money("39.99")
    private let dollar = CurrencyFormat.forCurrency("USD")
    private let steps = WaysToPayFixtures.steps("USA", [(2, "35.99"), (10, "31.99"), (50, "27.99")])

    @Test func twelveSeatsAsOnTheBoard() {
        #expect(GroupPriceExample.seats(for: steps) == 12)
        let example = GroupPriceExample(seats: 12, first: first, steps: steps)
        #expect(example.total == PricingFixtures.money("423.88"))
        #expect(example.text(dollar, period: "a year")
            == "12 seats cost $423.88 a year: 1 at $39.99, 8 at $35.99 and 3 at $31.99. Each seat pays the price of its own step.")
        #expect(example.text(dollar, period: "a year", from: "2027-01-15")
            == "From \(WaysToPayText.day("2027-01-15")), 12 seats cost $423.88 a year: 1 at $39.99, 8 at $35.99 and 3 at $31.99.")
    }

    /// Seats before the first step cost what the first one does.
    @Test func aStepFromFiveLeavesFourAtTheFirstPrice() {
        let steps = WaysToPayFixtures.steps("USA", [(5, "29.99")])
        let example = GroupPriceExample(seats: 7, first: first, steps: steps)
        #expect(example.parts == [.init(seats: 4, price: first), .init(seats: 3, price: PricingFixtures.money("29.99"))])
        #expect(example.parts.map(\.seats).reduce(0, +) == 7)
    }

    @Test func fewerSeatsThanTheFirstStep() {
        let steps = WaysToPayFixtures.steps("USA", [(5, "29.99")])
        #expect(GroupPriceExample(seats: 3, first: first, steps: steps).parts == [.init(seats: 3, price: first)])
    }

    /// Never "102 seats" for a set that only starts far up.
    @Test func theNumberOfSeatsFitsTheSteps() {
        #expect(GroupPriceExample.seats(for: WaysToPayFixtures.steps("USA", [(2, "35.99")])) == 4)
        #expect(GroupPriceExample.seats(for: WaysToPayFixtures.steps("USA", [(50, "35.99")])) == 52)
        #expect(GroupPriceExample.seats(for: []) == 1)
    }
}
