//
//  PriceRecommenderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The suggestions on the prototype's sample data (design README, section 11).
/// The sample's grid is simulated, so every suggestion here is Not very sure
/// (HowSure itself is in `PriceConfidenceRuleTests` and
/// `PriceRecommenderConfidenceTests`).
@Suite("PriceRecommender")
struct PriceRecommenderTests {
    private let sample = PricingFixtures.sample

    private func money(_ text: String) -> Decimal {
        PricingFixtures.money(text)
    }

    private func recommendation(_ code: String, canReadSales: Bool = true) throws -> Recommendation {
        try sample.recommendation(for: PricingFixtures.territory(code), subscription: .annual, canReadSales: canReadSales)
    }

    @Test func brazilFeelsTwiceTheUSPriceWithFewStarts() throws {
        let brazil = try recommendation("BR")
        #expect(brazil.price.customerPrice == money("109.90"))
        #expect(brazil.currentPrice == money("219.90"))
        #expect(brazil.confidence == .low)
        #expect(!brazil.howSureReason.isEmpty)
        #expect(brazil.reason == "Feels like \(PricingText.ratio(2.0)) the US price · many page views, few starts")
        #expect(brazil.feelsLikeText == "$80")
        #expect(brazil.feelsLikeSuggestedText == "$40")
        #expect(brazil.ratioText == PricingText.ratio(2.0))
        #expect(brazil.suggestedRatioText == PricingText.ratio(1.0))
        #expect(brazil.factor == money("0.5"))
        #expect(brazil.likelyHoldsPeopleBack)
        #expect(brazil.summary == "R$ 219,90 equalized × \(money("0.5").trimmed(maxPlaces: 3)) = R$ 109,95 → above floor → R$ 109,90")
        #expect(brazil.basis == [
            "Purchasing power: World Bank 2024 price level \(money("0.5").text(2))",
            "Your sales, last 90 days: \(PricingText.grouped(4800)) page views · 31 starts · "
                + "\(PricingText.percent(0.0065)) (US \(PricingText.percent(0.0239)))",
        ])
    }

    @Test func mexicosEarlierCutIsInWhatItsBasedOn() throws {
        let mexico = try recommendation("MX")
        #expect(mexico.currentPrice == 549)
        #expect(mexico.price.customerPrice == 439)
        // 16 → 22 starts: under 30 a side, and the grid is simulated.
        #expect(mexico.confidence == .low)
        #expect(mexico.reason == "Feels like \(PricingText.ratio(1.2)) the US price")
        #expect(!mexico.isHolding)
        let july = PricingText.date(PricingSampleData.date("2026-07-14"))
        #expect(mexico.basis.last == "Earlier change, \(july): MX$ 739.00 → MX$ 549.00, starts 16 → 22 in 28 days")
    }

    @Test func turkiyeHoldsBecauseTheLastCutDidNotLiftStarts() throws {
        let turkiye = try recommendation("TR")
        #expect(turkiye.isHolding)
        #expect(turkiye.isUnchanged)
        #expect(turkiye.price.customerPrice == money("1199.99"))
        #expect(turkiye.confidence == .low)
        #expect(turkiye.reason == "Last cut didn’t lift starts · holding")
        #expect(turkiye.summary == "Holding at ₺1.199,99")
        #expect(!turkiye.likelyHoldsPeopleBack)
        #expect(turkiye.basis[1].hasSuffix(", too few to count"))
    }

    @Test func japanConvertsWellSoTheStepIsHalved() throws {
        let japan = try recommendation("JP")
        #expect(japan.isSoftStep)
        #expect(japan.price.customerPrice == 4800)
        #expect(japan.reason == "Feels like \(PricingText.ratio(1.7)) the US price · converts well, smaller step")
        #expect(japan.calculation?.multiplier == money("0.8"))
    }

    @Test func indiaIsHeldAtTheFloor() throws {
        let india = try recommendation("IN")
        #expect(india.price.customerPrice == 1049)
        #expect(india.reason == "Feels like \(PricingText.ratio(2.9)) the US price · many page views, few starts · held at the floor")
        #expect(india.feelsLikeText == "$118")
    }

    @Test func pricesAtOrBelowTheLocalLevelStay() throws {
        let switzerland = try recommendation("CH")
        #expect(switzerland.isUnchanged)
        #expect(switzerland.reason == "Already below the local price level")
        #expect(switzerland.confidence == .low)
        let norway = try recommendation("NO")
        #expect(norway.reason == "Already matches local purchasing power")
        #expect(norway.basis.last == "Your sales: too few in this territory to count")
    }

    @Test func withoutSalesOnlyPurchasingPowerCounts() throws {
        let brazil = try recommendation("BR", canReadSales: false)
        #expect(brazil.price.customerPrice == money("109.90"))
        #expect(brazil.confidence == .low)
        #expect(brazil.reason == "Feels like \(PricingText.ratio(2.0)) the US price")
        #expect(brazil.basis.last == "Sales: this key’s role can’t read Sales and Trends")
        #expect(brazil.howSureReason == "Purchasing power only: this key’s role can’t read sales.")
        #expect(brazil.evidence == nil)
        let turkiye = try recommendation("TR", canReadSales: false)
        #expect(!turkiye.isHolding)
        #expect(turkiye.confidence == .low)
    }

    @Test func baseTerritoryHasNoSuggestion() throws {
        let unitedStates = try recommendation("US")
        #expect(unitedStates.isBaseTerritory)
        #expect(unitedStates.isUnchanged)
        #expect(unitedStates.confidence == nil)
        #expect(unitedStates.calculation == nil)
        #expect(unitedStates.reason == "Base territory")
        #expect(unitedStates.feelsLikeText == "$40")
    }

    @Test func territoriesWithoutWorldBankDataSayWhereTheFactorCameFrom() throws {
        let anguilla = try recommendation("AI")
        let level = money("0.55").text(2)
        #expect(anguilla.basis.first == "Purchasing power: World Bank 2024 price level \(level) (region median, no World Bank data)")
    }

    @Test func feelsLikeDividesByMultiplierAndFactor() {
        let feels = PriceRecommender.feelsLike(money("219.9"), equalizationMultiplier: money("5.5"), factor: money("0.5"))
        #expect(feels.rounded(scale: 2) == money("79.96"))
        #expect(PriceRecommender.feelsLike(10, equalizationMultiplier: 0, factor: 1) == 10)
    }

    @Test func confidenceBarsAndTitles() {
        #expect(RecommendationConfidence.allCases.map(\.bars) == [1, 2, 3])
        #expect(RecommendationConfidence.medium.title == "Medium confidence")
        #expect(RecommendationConfidence.low < .high)
    }

    // MARK: - Small steps

    /// Ecuador (US dollars) at a World Bank level of 0.5 and a $10 base:
    /// the target is $5.
    private func ecuador(current: String) throws -> Recommendation {
        let snapshot = PricingFixtures.snapshot([.worldBank: ["USA": 1, "ECU": money("0.5")]])
        let recommender = PriceRecommender(calculator: PriceCalculator(snapshot: snapshot))
        let input = try PriceCalculationInput(
            territory: PricingFixtures.territory("EC"),
            basePrice: 10,
            equalizedPrice: 10,
            ladder: PricingFixtures.ladder(["4.99", "5.19", "7.99", "9.99"], territoryID: "ECU"),
            currentPrice: money(current)
        )
        return recommender.recommend(input, evidence: .unavailable)
    }

    @Test func aStepUnderFivePercentKeepsTodaysPrice() throws {
        let close = try ecuador(current: "5.19")
        #expect(close.isUnchanged)
        #expect(close.price.customerPrice == money("5.19"))
        #expect(close.reason == "Already matches local purchasing power")
        #expect(close.summary.hasPrefix("Kept at "))
        #expect(close.summary.hasSuffix(" · close to the target"))
        #expect(!close.likelyHoldsPeopleBack)
    }

    @Test func aStepOfFivePercentOrMoreIsSuggested() throws {
        let far = try ecuador(current: "7.99")
        #expect(!far.isUnchanged)
        #expect(far.price.customerPrice < money("7.99"))
        #expect(far.reason.hasPrefix("Feels like \(PricingText.ratio(1.6)) the US price"))
    }

    @Test func aMeaningfulChangeIsFivePercentOfTodaysPrice() {
        #expect(!PriceRecommender.isMeaningfulChange(from: 10000, to: 9999))
        #expect(!PriceRecommender.isMeaningfulChange(from: 79, to: 77))
        #expect(!PriceRecommender.isMeaningfulChange(from: 1150, to: 1149))
        #expect(PriceRecommender.isMeaningfulChange(from: 100, to: 95))
        #expect(PriceRecommender.isMeaningfulChange(from: 0, to: 1))
    }

    @Test func sampleHas146TerritoriesLikelyHoldingPeopleBack() {
        let held = sample.catalog.territories.count {
            sample.recommendation(for: $0, subscription: .annual).likelyHoldsPeopleBack
        }
        #expect(held == 146)
    }
}
