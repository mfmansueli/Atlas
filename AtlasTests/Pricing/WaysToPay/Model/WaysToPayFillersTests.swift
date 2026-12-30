//
//  WaysToPayFillersTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The other countries' prices from the ones set in one: Apple's answer
/// where it fits, else the same share of the country's own price.
@Suite("Ways to Pay · the other countries")
struct WaysToPayFillersTests {
    private typealias Fixtures = WaysToPayFixtures

    // MARK: - Paying monthly

    private func monthly(_ equalized: [String: WaysToPayPoint]) -> MonthlyPriceFiller {
        MonthlyPriceFiller(
            territoryID: "DEU", price: PricingFixtures.money("3.99"), yearly: Fixtures.yearlyPrices.mapValues(PricingFixtures.money), equalized: equalized
        )
    }

    @Test func applesPricesCountWhereTheyFit() {
        let filler = monthly(["GBR": Fixtures.monthPoint("GBR", "3.99"), "JPN": Fixtures.monthPoint("JPN", "600")])
        #expect(filler.missing(in: ["DEU", "GBR", "JPN"]).isEmpty)
        #expect(filler.prices(in: ["GBR", "JPN"], ladders: [:]).mapValues(\.price) == ["GBR": PricingFixtures.money("3.99"), "JPN": 600])
    }

    /// Japan's yearly price was set apart: Apple's ¥800 a month is over 1.5
    /// times it.
    @Test func aPriceOutsideTheRangeIsWorkedOut() {
        let filler = monthly(["GBR": Fixtures.monthPoint("GBR", "3.99"), "JPN": Fixtures.monthPoint("JPN", "800")])
        #expect(filler.missing(in: ["DEU", "GBR", "JPN"]) == ["JPN"])
        let prices = filler.prices(in: ["GBR", "JPN"], ladders: ["JPN": Fixtures.monthlyLadder("JPN")])
        #expect(prices["JPN"] == Fixtures.monthPoint("JPN", "580"))
    }

    @Test func aCountryWhereNothingFitsIsLeftOut() {
        #expect(monthly([:]).prices(in: ["GBR"], ladders: [:]).isEmpty)
    }

    // MARK: - Groups

    private func groups(_ equalized: [String: EqualizedGroupPrice], ladders: [String: PricePointLadder]) -> GroupPriceFiller {
        GroupPriceFiller(territoryID: "USA", steps: Fixtures.american, prices: Fixtures.ways().prices, equalized: equalized, ladders: ladders)
    }

    @Test func applesStepsCountWhereTheFirstSeatIsApples() {
        let answer = EqualizedGroupPrice(firstPointID: "DEU-39.99", points: [2: "DEU-34.99", 10: "DEU-29.99"])
        let countries = groups(["DEU": answer], ladders: ["DEU": Fixtures.ladder("DEU")]).countries()
        #expect(countries["USA"] == Fixtures.american)
        #expect(countries["DEU"] == Fixtures.steps("DEU", [(2, "34.99"), (10, "29.99")]))
    }

    /// Another first price: Apple's steps could be over it, so they're as
    /// much cheaper than the country's own.
    @Test func aPriceSetApartKeepsTheSameShare() throws {
        let answer = EqualizedGroupPrice(firstPointID: "GBR-44.99", points: [2: "GBR-40.99", 10: "GBR-36.99"])
        let countries = groups(["GBR": answer], ladders: ["GBR": Fixtures.ladder("GBR")]).countries()
        let steps = try #require(countries["GBR"])
        #expect(steps.map(\.fromSeats) == [2, 10])
        #expect(steps.map(\.price) == ["31.99", "27.99"].map(PricingFixtures.money))
    }

    @Test func everyStepStaysUnderTheOneBefore() throws {
        // Thirty cents apart in dollars: the same ¥5,200 in Japan.
        var filler = groups([:], ladders: ["JPN": Fixtures.ladder("JPN")])
        filler.steps = Fixtures.steps("USA", [(2, "35.99"), (10, "35.69")])
        let steps = try #require(filler.countries()["JPN"])
        #expect(steps.map(\.price) == [5200, 5100])
    }

    /// Without room for every step the country isn't in it: its price stays.
    @Test func aCountryWithoutRoomStaysAsItIs() {
        let ladder = PricePointLadder(territoryID: "JPN", currencyCode: "JPY", points: [PricePoint(customerPrice: 5700, proceeds: 0, appStoreConnectID: "a")])
        #expect(groups([:], ladders: ["JPN": ladder]).countries()["JPN"] == nil)
        #expect(groups([:], ladders: [:]).countries().keys.sorted() == ["USA"])
    }
}
