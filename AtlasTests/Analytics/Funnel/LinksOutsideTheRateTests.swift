//
//  LinksOutsideTheRateTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Downloads that start from a link have no impression before them: the
/// share of impressions leaves them out, and a link campaign that ends
/// isn't a worse page.
@Suite("Analytics · links aren't impressions")
struct LinksOutsideTheRateTests {
    private typealias Data = AnalyticsTestData

    private func dataset(linkViewsNow: Int, linkViewsBefore: Int, searchViewsNow: Int = 600) -> AnalyticsDataset {
        var dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal")
        dataset.sellsSubscriptions = false
        dataset.engagement = [
            Data.fact(impressions: 10000, views: searchViewsNow, downloads: 100),
            Data.fact(source: "App Referrer", views: linkViewsNow, downloads: linkViewsNow / 2),
            Data.fact(back: 28, impressions: 10000, views: 600, downloads: 100),
            Data.fact(back: 28, source: "App Referrer", views: linkViewsBefore, downloads: linkViewsBefore / 2),
            Data.fact(back: 55, impressions: 1),
        ]
        return dataset
    }

    @Test func onlySearchAndBrowseAreInTheShareOfImpressions() throws {
        let report = try #require(FunnelReport.make(dataset(linkViewsNow: 400, linkViewsBefore: 400), days: 28))
        #expect(report.totals.downloads == 300)
        #expect(report.impressionRate.fraction == 0.01)
        #expect(report.step(.pageViews)?.rate.fraction == 0.06)
        #expect(report.totals.linkDownloads == 200)
        #expect(report.totals.linkPageViews == 400)
        let summary = try #require(FunnelStepSummary.make(report).first { $0.stage == .downloads })
        #expect(summary.links == "Links brought 200 more, from 400 page views.")
        #expect(summary.tooltip.contains("Links brought 200 more"))
    }

    @Test func aLinkCampaignThatEndsIsNoWorsePage() throws {
        let report = try #require(FunnelReport.make(dataset(linkViewsNow: 0, linkViewsBefore: 4000), days: 28))
        #expect(report.worstStep == nil)
    }

    @Test func aPageThatOpensLessFromSearchStillIs() throws {
        let report = try #require(FunnelReport.make(dataset(linkViewsNow: 400, linkViewsBefore: 400, searchViewsNow: 300), days: 28))
        #expect(report.worstStep?.stage == .pageViews)
    }
}
