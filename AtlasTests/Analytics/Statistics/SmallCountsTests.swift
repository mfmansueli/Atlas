//
//  SmallCountsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Analytics · small counts, more than the total, exact tests")
struct SmallCountsTests {
    // MARK: - More than the total

    @Test func moreDownloadsThanPageViewsIsNotAShareAndNeverNaN() {
        let interval = AnalyticsStatistics.wilson(count: 312, total: 280)
        #expect(!interval.low.isNaN && !interval.high.isNaN)
        #expect(interval.high <= 1)
        #expect(interval.isOverTotal)
        #expect(abs(interval.value - 312.0 / 280.0) < 0.0001)
        let rate = AnalyticsStatistics.rate(count: 312, total: 280, average: 0.3)
        #expect(rate == .moreThanTotal(count: 312, total: 280))
        #expect(rate.measured == nil)
        #expect(rate.text == AnalyticsText.times(312.0 / 280.0))
        #expect(rate.detail().contains("312 against 280"))
        #expect(rate.howSure == nil)
    }

    // MARK: - Under three

    @Test func underThreeGivesAOneSidedUpperBound() throws {
        // 0 trials of 24 downloads: 90% likely under 9.1%.
        let rate = AnalyticsStatistics.rate(count: 0, total: 24)
        #expect(rate == .tooFew(count: 0, total: 24))
        let bound = try #require(rate.upperBound)
        #expect(abs(bound - 0.0915) < 0.001)
        #expect(AnalyticsText.fewerThan(bound) == "fewer than 1 in 10")
        #expect(AnalyticsText.fewerThan(bound, startsSentence: true) == "Fewer than 1 in 10")
        #expect(rate.howSure == .notVerySure)
        #expect(rate.detail().contains("fewer than 1 in 10"))
        // Clopper–Pearson for 1 and 2.
        #expect(abs(AnalyticsStatistics.upperBound(count: 1, total: 40) - 0.0938) < 0.001)
        #expect(abs(AnalyticsStatistics.upperBound(count: 2, total: 10) - 0.4496) < 0.001)
    }

    @Test func anUpperBoundThatSaysNothingIsLeftOut() {
        // 1 of 3: the bound is over one half.
        #expect(AnalyticsStatistics.rate(count: 1, total: 3).upperBound == nil)
        // Three or more, even with few before: counts only, as before.
        #expect(AnalyticsStatistics.rate(count: 4, total: 21).upperBound == nil)
        #expect(AnalyticsStatistics.rate(count: 4, total: 21).howSure == nil)
    }

    @Test func oneInNIsRoundedDownSoItStaysTrue() {
        // 0 of 300: under 0.77%, 1 in 130.8.
        #expect(AnalyticsText.fewerThan(0.007_646) == "fewer than 1 in 130")
        #expect(AnalyticsText.fewerThan(0.0625) == "fewer than 1 in 15")
        #expect(AnalyticsText.fewerThan(0.45) == "fewer than 1 in 2")
    }

    // MARK: - A zero baseline

    @Test func aZeroBaselineIsTestedExactly() {
        // 12 of 400 against none of 400: Fisher's p 0.00045.
        let comparison = AnalyticsStatistics.compareAllowingFew(count: 12, total: 400, previousCount: 0, previousTotal: 400)
        #expect(comparison.outcome == .higher(.sure))
        #expect(comparison.zScore > AnalyticsStatistics.z99)
        #expect(comparison.points.map { ($0 * 10).rounded() } == 30)
        // The plain test still calls it too few.
        #expect(AnalyticsStatistics.compare(count: 12, total: 400, previousCount: 0, previousTotal: 400) == .tooFew)
        // 2 against 1 is chance.
        #expect(AnalyticsStatistics.compareAllowingFew(count: 2, total: 400, previousCount: 1, previousTotal: 400).outcome == .same)
        // Totals still need their minimum.
        #expect(AnalyticsStatistics.compareAllowingFew(count: 0, total: 40, previousCount: 9, previousTotal: 40).outcome == .tooFew)
    }

    @Test func fisherMatchesTheExactProbability() {
        #expect(abs(AnalyticsStatistics.fisherTwoSided(count: 12, total: 400, previousCount: 0, previousTotal: 400) - 0.000_449) < 0.000_01)
        #expect(abs(AnalyticsStatistics.fisherTwoSided(count: 0, total: 24, previousCount: 6, previousTotal: 30) - 0.046) < 0.001)
        #expect(abs(AnalyticsStatistics.fisherTwoSided(count: 2, total: 400, previousCount: 1, previousTotal: 400) - 1) < 0.000_001)
    }

    // MARK: - The normal scale

    @Test func probabilitiesAndZAgree() {
        #expect(abs(AnalyticsStatistics.normalQuantile(0.95) - 1.6449) < 0.0001)
        #expect(abs(AnalyticsStatistics.normalQuantile(0.995) - 2.5758) < 0.0001)
        #expect(abs(AnalyticsStatistics.normalQuantile(0.5)) < 0.000_001)
        #expect(abs(AnalyticsStatistics.normalQuantile(0.001) + 3.0902) < 0.0001)
        #expect(abs(AnalyticsStatistics.twoSidedP(1.645) - 0.1) < 0.001)
        #expect(abs(AnalyticsStatistics.zScore(twoSidedP: 0.01, sign: -1) + 2.5758) < 0.0001)
        #expect(AnalyticsStatistics.zScore(twoSidedP: 1, sign: 1) == 0)
    }

    @Test func howSureIsTheClaimsTestNotTheRangesWidth() {
        #expect(AnalyticsStatistics.howSure(score: 3) == .sure)
        #expect(AnalyticsStatistics.howSure(score: -2) == .fairlySure)
        #expect(AnalyticsStatistics.howSure(score: 1) == .notVerySure)
        #expect(ComparisonOutcome.lower(.sure).howSure == .sure)
        #expect(ComparisonOutcome.same.howSure == .notVerySure)
        #expect(ComparisonOutcome.tooFew.howSure == nil)
        #expect(ComparisonOutcome.higher(.fairlySure).isReal)
        #expect(!ComparisonOutcome.same.isReal)
    }
}
