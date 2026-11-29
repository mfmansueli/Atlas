//
//  OwnTrafficDetectorTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Board 96's rule: a territory whose search page views are many times
/// everywhere else's, surely so, with another sign pointing the same way
/// (this Mac's region, where the ratings come from, few downloads).
@MainActor
@Suite("Analytics · Is this you?")
struct OwnTrafficDetectorTests {
    private typealias Data = AnalyticsTestData

    private let period = AnalyticsPeriod(first: Data.through.adding(-27), last: Data.through)

    /// Italy 88 → 26 page views → 3 downloads; elsewhere 724 → 27 → 11.
    private var dataset: AnalyticsDataset {
        AnalyticsDataset(appID: Data.appID, appName: "Alba", engagement: [
            Data.fact(territory: "IT", impressions: 88, views: 26, downloads: 3),
            Data.fact(territory: "US", impressions: 402, views: 13, downloads: 6),
            Data.fact(territory: "DE", impressions: 322, views: 14, downloads: 5),
            Data.fact(territory: "US", source: "App Referrer", views: 24, downloads: 11),
        ])
    }

    private let italianRatings = TerritoryRatings(counts: ["IT": 2], averages: ["IT": 5])

    @Test func italyStandsOutWithTwoSignsFairlySure() throws {
        let suspect = try #require(OwnTrafficDetector.suspect(dataset, period: period, region: "IT", ratings: italianRatings, skip: []))
        #expect(suspect.territory == "IT")
        #expect(suspect.impressions == 88)
        #expect(suspect.restImpressions == 724)
        #expect(suspect.restPageViews == 27, "Only search counts: App Referrer has no impressions")
        #expect(suspect.ratio > 7)
        #expect(suspect.regionMatches)
        #expect(suspect.ratingsComeFromIt)
        #expect(suspect.sureness == .fairlySure)
        #expect(suspect.leaveOutTitle == "Leave Italy Out")
        #expect(suspect.title.contains("Italy"))
    }

    @Test func oneSignIsNotVerySureAndNeverSure() throws {
        let suspect = try #require(OwnTrafficDetector.suspect(dataset, period: period, region: "IT", ratings: TerritoryRatings(), skip: []))
        #expect(suspect.supportCount == 1)
        #expect(suspect.sureness == .notVerySure)
    }

    @Test func pageViewsAloneAreNotEnough() {
        #expect(OwnTrafficDetector.suspect(dataset, period: period, region: "US", ratings: TerritoryRatings(), skip: []) == nil)
        #expect(OwnTrafficDetector.suspect(dataset, period: period, region: nil, ratings: TerritoryRatings(), skip: []) == nil)
    }

    @Test func anAnsweredTerritoryIsNeverAskedAgain() {
        #expect(OwnTrafficDetector.suspect(dataset, period: period, region: "IT", ratings: italianRatings, skip: ["IT"]) == nil)
    }

    @Test func smallNumbersNeverAsk() {
        let small = AnalyticsDataset(appID: Data.appID, appName: "Alba", engagement: [
            Data.fact(territory: "IT", impressions: 20, views: 8, downloads: 0),
            Data.fact(territory: "US", impressions: 400, views: 12, downloads: 4),
        ])
        #expect(OwnTrafficDetector.suspect(small, period: period, region: "IT", ratings: italianRatings, skip: []) == nil)
    }

    @Test func aHigherRateThatCouldBeChanceDoesntAsk() {
        let close = AnalyticsDataset(appID: Data.appID, appName: "Alba", engagement: [
            Data.fact(territory: "IT", impressions: 60, views: 6, downloads: 1),
            Data.fact(territory: "US", impressions: 900, views: 30, downloads: 9),
        ])
        #expect(OwnTrafficDetector.suspect(close, period: period, region: "IT", ratings: italianRatings, skip: []) == nil)
    }

    @Test func fewDownloadsFromThePageIsASign() {
        let suspect = OwnTrafficSuspect(
            territory: "IT", impressions: 90, pageViews: 30, downloads: 0, restImpressions: 800, restPageViews: 30, restDownloads: 10
        )
        #expect(OwnTrafficDetector.hasFewDownloads(suspect))
        #expect(OwnTrafficDetector.standsOut(suspect))
    }
}
#endif
