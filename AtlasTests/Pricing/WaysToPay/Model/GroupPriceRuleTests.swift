//
//  GroupPriceRuleTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What Apple refuses in a set of group prices, said while it's typed.
@Suite("Group price rule")
struct GroupPriceRuleTests {
    private let dollar = CurrencyFormat.forCurrency("USD")

    private func problem(_ steps: [(Int?, String?)], sellsToOrganizations: Bool = false) -> GroupPriceProblem? {
        GroupPriceRule.problem(
            in: steps.map { GroupPriceDraftStep(fromSeats: $0.0, price: $0.1.map(PricingFixtures.money)) }, first: PricingFixtures.money("39.99"),
            currency: dollar, sellsToOrganizations: sellsToOrganizations
        )
    }

    @Test func fallingPricesFromTwoSeatsAreFine() {
        #expect(problem([(2, "35.99"), (10, "31.99"), (50, "27.99"), (100, "23.99")]) == nil)
        #expect(problem([]) == nil)
    }

    @Test func fiveStepsWithTheFirstSeatAreTheMost() {
        let five = problem([(2, "35.99"), (5, "33.99"), (10, "31.99"), (50, "27.99"), (100, "23.99")])
        #expect(five?.kind == .tooMany)
        #expect(five?.text == "Apple allows five steps, with the first seat. Remove one.")
    }

    @Test func theFirstSeatPaysTheNormalPrice() {
        #expect(problem([(1, "35.99")])?.kind == .tooFewSeats)
        #expect(problem([(nil, "35.99")])?.kind == .noSeats)
    }

    /// One person buys up to 100 seats on the App Store; organizations more.
    @Test func overAHundredSeatsNeedsOrganizations() {
        #expect(problem([(101, "35.99")])?.kind == .tooManySeats)
        #expect(problem([(101, "35.99")], sellsToOrganizations: true) == nil)
    }

    @Test func eachStepStartsFromMoreSeats() {
        let same = problem([(10, "35.99"), (10, "31.99")])
        #expect(same?.kind == .notMoreSeats(10))
        #expect(same?.field == .seats)
        #expect(same?.text == "The step before starts at 10. Start this one from more seats.")
    }

    @Test func eachStepCostsLess() {
        #expect(problem([(2, "39.99")])?.text == "Each step has to cost less than the one before. Set it under $39.99.")
        #expect(problem([(2, "35.99"), (10, "35.99")])?.kind == .notCheaper("$35.99"))
        #expect(problem([(2, nil)])?.kind == .noPrice(2))
        #expect(problem([(2, "0")])?.kind == .noPrice(2))
    }

    @Test func theProblemNamesItsStep() {
        let steps = [GroupPriceDraftStep(fromSeats: 2, price: 30), GroupPriceDraftStep(fromSeats: 10, price: 32)]
        let problem = GroupPriceRule.problem(in: steps, first: 40, currency: dollar)
        #expect(problem?.stepID == steps[1].id)
        #expect(problem?.field == .price)
    }
}
