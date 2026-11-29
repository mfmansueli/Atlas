//
//  MixComparisonTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Analytics · downloads per impression, source by source")
struct MixComparisonTests {
    private typealias Data = AnalyticsTestData

    @Test func aTerritorySeenOnlyInBrowseIsntWorseForIt() throws {
        // Search converts at 4%, browse at 0.5%. Japan only shows in browse.
        let facts = [
            Data.fact(territory: "JP", source: "App Store Browse", impressions: 10000, downloads: 50),
            Data.fact(territory: "US", source: "App Store Search", impressions: 50000, downloads: 2000),
            Data.fact(territory: "US", source: "App Store Browse", impressions: 10000, downloads: 50),
        ]
        // All sources together, Japan looks far worse: 0.5% against 3.4%.
        #expect(AnalyticsStatistics.rate(count: 50, total: 10000, average: 2050.0 / 60000).measured?.standing == .worse)
        let japan = try #require(FindingRules.conversionByTerritory(facts)["JP"])
        #expect(japan.comparison.outcome == .same)
        #expect(abs(japan.expected - 50) < 0.001)
        #expect(abs(japan.lost) < 0.001)
    }

    @Test func aTerritoryWorseInEverySourceIsLower() throws {
        let facts = [
            Data.fact(territory: "DE", source: "App Store Search", impressions: 20000, downloads: 300),
            Data.fact(territory: "US", source: "App Store Search", impressions: 50000, downloads: 2000),
        ]
        let germany = try #require(FindingRules.conversionByTerritory(facts)["DE"])
        #expect(germany.comparison.outcome == .lower(.sure))
        #expect(abs(germany.expected - 800) < 0.001)
        #expect(abs(germany.lost - 500) < 0.001)
        #expect(abs((germany.expectedFraction ?? 0) - 0.04) < 0.000_001)
        #expect(germany.rate.text == AnalyticsText.percent(0.015))
    }

    @Test func tooFewImpressionsAreTooFew() {
        let mix = AnalyticsStatistics.compareMix([MixStratum(count: 0, total: 20, referenceCount: 100, referenceTotal: 1000)])
        #expect(mix.comparison.outcome == .tooFew)
        #expect(AnalyticsStatistics.compareMix([]).comparison.outcome == .tooFew)
    }
}
