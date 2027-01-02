//
//  PriceRecommenderTruthTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Small wrong numbers in Pricing's texts: the floor is always said, the
/// day counts are the reports' real ones, and a raise isn't held like a
/// cut. Ecuador (US dollars) at a World Bank level of 0.2 and a $10 base:
/// the target is $2 and the floor (30%) $3.
@Suite("PriceRecommender · what the texts say")
struct PriceRecommenderTruthTests {
    private static let asOf = PricingSampleData.date("2026-11-22")

    private func recommender(isApproximate: Bool = true) -> PriceRecommender {
        var snapshot = PricingFixtures.snapshot([.worldBank: ["USA": 1, "ECU": PricingFixtures.money("0.2")]])
        snapshot.isApproximate = isApproximate
        return PriceRecommender(calculator: PriceCalculator(snapshot: snapshot), asOf: Self.asOf)
    }

    private func ecuador(current: String) throws -> PriceCalculationInput {
        try PriceCalculationInput(
            territory: PricingFixtures.territory("EC"),
            basePrice: 10,
            equalizedPrice: 10,
            ladder: PricingFixtures.ladder(["0.99", "1.99", "2.99", "3.49", "4.99", "7.99"], territoryID: "ECU"),
            currentPrice: PricingFixtures.money(current)
        )
    }

    private func evidence(days: Int = 90, recentDays: Int = 28, prior: PriorPriceChange? = nil) -> SalesEvidence {
        var evidence = SalesEvidence(
            canReadSales: true,
            signal: SalesSignal(pageViews: 400, starts: 14, downloads: 60, trialStarts: 12, paidStarts: 5),
            baseSignal: SalesSignal(pageViews: 1000, starts: 20, trialStarts: 18),
            priorChange: prior,
            availability: .available,
            recentSignal: SalesSignal(pageViews: 120, starts: 4, trialStarts: 4, paidStarts: 1),
            usesTrials: true,
            hasRealGrid: true,
            readThrough: Self.asOf
        )
        evidence.signalDays = days
        evidence.recentSignalDays = recentDays
        return evidence
    }

    /// A price that already feels cheap (0.5×) but sits under the floor:
    /// "held at the floor" is said, not dropped because the ratio is low.
    @Test func theFloorIsSaidWhateverThePriceFeelsLike() throws {
        let recommendation = try recommender().recommend(ecuador(current: "0.99"), evidence: evidence())
        #expect(recommendation.calculation?.raisedToFloor == true)
        #expect(recommendation.reason.hasPrefix("Feels like \(PricingText.ratio(0.5)) the US price"))
        #expect(recommendation.reason.hasSuffix(" · held at the floor"))
    }

    @Test func textsSayTheDaysTheReportsCover() throws {
        let recommendation = try recommender(isApproximate: false).recommend(ecuador(current: "7.99"), evidence: evidence(days: 22, recentDays: 22))
        #expect(recommendation.basis.contains { $0.hasPrefix("Your sales, last 22 days: 400 page views · 60 downloads · 14 starts") })
        #expect(recommendation.howSureReason.contains("in 22 days"))
        #expect(recommendation.evidence?.tip.contains("22 days: 120 page views") == true)
        #expect(!recommendation.basis.joined().contains("90 days"))
    }

    @Test func aRaiseThatDidntLiftStartsIsNotHeld() throws {
        let raise = PriorPriceChange(
            date: PricingSampleData.date("2026-07-14"), previousPrice: PricingFixtures.money("4.99"),
            before: SalesSignal(pageViews: 1000, starts: 20), after: SalesSignal(pageViews: 1000, starts: 15),
            newPrice: PricingFixtures.money("7.99")
        )
        let recommendation = try recommender().recommend(ecuador(current: "7.99"), evidence: evidence(prior: raise))
        #expect(!recommendation.isHolding)
        #expect(!recommendation.reason.contains("last cut lifted starts"))
        let cut = PriorPriceChange(
            date: PricingSampleData.date("2026-07-14"), previousPrice: PricingFixtures.money("9.99"),
            before: SalesSignal(pageViews: 1000, starts: 20), after: SalesSignal(pageViews: 1000, starts: 15),
            newPrice: PricingFixtures.money("7.99")
        )
        #expect(try recommender().recommend(ecuador(current: "7.99"), evidence: evidence(prior: cut)).isHolding)
    }

    @Test func theMCPWindowsSayTheirDaysAndWhatConversionCounts() {
        let json = MCPPriceTrustJSON.signal(SalesSignal(pageViews: 840, starts: 12, downloads: 96), days: 22)
        #expect(json["days"] == .int(22))
        #expect(json["conversion"] == .double(0.125))
        #expect(json["conversionOf"] == .string("downloads"))
        let views = MCPPriceTrustJSON.signal(SalesSignal(pageViews: 1000, starts: 12), days: 90)
        #expect(views["conversionOf"] == .string("pageViews"))
        #expect(MCPPriceTrustJSON.signal(SalesSignal(pageViews: 1000, starts: 12))["days"] == nil)
    }
}
