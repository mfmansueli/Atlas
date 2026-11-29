//
//  CountComparisonTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Analytics · counts against counts (Poisson)")
struct CountComparisonTests {
    @Test func threeAgainstOneIsChanceNotPlusTwoHundredPercent() {
        let comparison = AnalyticsStatistics.compareCounts(3, previous: 1)
        #expect(comparison.outcome == .same)
        #expect(comparison.changeText == nil)
        #expect(comparison.ratio == 3)
        #expect(comparison.howSure == .notVerySure)
    }

    @Test func aRealChangeSaysItsPercent() {
        // 184,200 against 171,900 impressions.
        let comparison = AnalyticsStatistics.compareCounts(184_200, previous: 171_900)
        #expect(comparison.outcome == .higher(.sure))
        #expect(comparison.changeText == "+7%")
        #expect(AnalyticsStatistics.compareCounts(9870, previous: 10420).changeText == "−5%")
        // 12 against 1, exact: p 0.0034.
        #expect(AnalyticsStatistics.compareCounts(12, previous: 1).outcome == .higher(.sure))
    }

    @Test func aZeroBeforeHasNoPercentButCanBeReal() {
        let comparison = AnalyticsStatistics.compareCounts(20, previous: 0)
        #expect(comparison.isReal)
        #expect(comparison.ratio == nil)
        #expect(comparison.changeText == nil)
        #expect(AnalyticsStatistics.compareCounts(0, previous: 0).outcome == .same)
    }

    @Test func exposureComparesAWeekWithFourWeeks() {
        // 210 in 7 days against 1,400 in 28 (350 a week): 40% fewer.
        let comparison = AnalyticsStatistics.compareCounts(210, exposure: 7, previous: 1400, previousExposure: 28)
        #expect(comparison.outcome.isLower)
        #expect(comparison.change.map { ($0 * 100).rounded() } == -40)
        #expect(comparison.changeText == "−40%")
    }

    @Test func dispersionWidensTheTest() {
        let plain = AnalyticsStatistics.compareCounts(2660, exposure: 7, previous: 14000, previousExposure: 28)
        #expect(plain.outcome == .lower(.sure))
        let noisy = AnalyticsStatistics.compareCounts(2660, exposure: 7, previous: 14000, previousExposure: 28, dispersion: 180)
        #expect(noisy.outcome == .same)
        #expect(abs(noisy.zScore) < abs(plain.zScore))
    }

    @Test func dispersionIsVarianceOverMeanAtLeastOne() {
        #expect(AnalyticsStatistics.dispersion(of: [500, 500, 500]) == 1)
        #expect(AnalyticsStatistics.dispersion(of: [200, 800, 200, 800]) == 240)
        #expect(AnalyticsStatistics.dispersion(of: [3]) == 1)
        #expect(AnalyticsStatistics.dispersion(of: [0, 0]) == 1)
    }
}
