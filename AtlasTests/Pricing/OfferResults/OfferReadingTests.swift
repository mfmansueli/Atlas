//
//  OfferReadingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Offer results: bounds and readings")
struct OfferReadingTests {
    @Test("0 of 24 is a bound, Too few and Not very sure, never 0%")
    func zeroOfTwentyFourIsABound() {
        let reading = OfferReading(after: OfferFraction(count: 0, total: 24))
        #expect(reading.isTooFew)
        #expect(reading.verdict == .tooFew)
        #expect(reading.howSure == .notVerySure)
        #expect(reading.valueText == "Under 1 in 10")
        #expect(!reading.valueText.contains("0%"))
        #expect(reading.valueIsWords)
        #expect(!reading.isAnswered)
    }

    @Test("The bound is Clopper–Pearson's 90% upper bound")
    func boundIsTheUpperBound() throws {
        let bound = try #require(OfferReading.bound(OfferFraction(count: 0, total: 24)))
        #expect(abs(bound - AnalyticsStatistics.upperBound(count: 0, total: 24)) < 0.000_001)
        #expect(bound < 0.1)
        #expect(bound > 0.08)
    }

    @Test("A bound that says nothing shows the count instead")
    func uselessBoundShowsCount() {
        #expect(OfferReading.bound(OfferFraction(count: 2, total: 3)) == nil)
        #expect(OfferReading.text(OfferFraction(count: 2, total: 3)) == OfferFraction(count: 2, total: 3).ofText)
        #expect(OfferReading.text(.empty) == "—")
    }

    @Test("Under 10 events or a total under 30 is too few", arguments: [(9, 400), (12, 29), (0, 0)])
    func tooFew(count: Int, total: Int) {
        #expect(OfferReading.isTooFew(OfferFraction(count: count, total: total)))
    }

    @Test("Enough events read as a percent")
    func enoughIsAPercent() {
        let reading = OfferReading(after: OfferFraction(count: 304, total: 3100))
        #expect(!reading.isTooFew)
        #expect(reading.valueText == AnalyticsText.percent(304.0 / 3100))
        #expect(!reading.valueIsWords)
        // Nothing to compare with: no verdict, the range's own precision.
        #expect(reading.verdict == nil)
        #expect(reading.howSure != nil)
    }

    @Test("A clear drop against before is Worse")
    func clearDropIsWorse() {
        let reading = OfferReading(after: OfferFraction(count: 304, total: 3100), before: OfferFraction(count: 412, total: 3120))
        #expect(reading.verdict == .worse)
        #expect((reading.howSure ?? .notVerySure) >= .fairlySure)
        #expect(reading.isAnswered)
    }

    @Test("A clear rise against before is Better")
    func clearRiseIsBetter() {
        let reading = OfferReading(after: OfferFraction(count: 412, total: 3120), before: OfferFraction(count: 304, total: 3100))
        #expect(reading.verdict == .better)
    }

    @Test("A before under 30 isn't compared")
    func smallBeforeIsNotCompared() {
        let reading = OfferReading(after: OfferFraction(count: 40, total: 300), before: OfferFraction(count: 2, total: 20))
        #expect(reading.comparison == nil)
        #expect(reading.verdict == nil)
    }

    @Test("Under 1 in N uses the bound's whole denominator")
    func underText() {
        #expect(OfferResultsText.under(0.0914) == "Under 1 in 10")
        #expect(OfferResultsText.denominator(0.0914) == 10)
        #expect(OfferResultsText.denominator(0.2) == 5)
    }

    @Test("The trials title names the bound")
    func trialsTitle() {
        let reading = OfferReading(after: OfferFraction(count: 0, total: 24))
        #expect(OfferResultsText.trialsTitle(reading) == "Trials: fewer than 1 in 10 start one")
    }
}
