//
//  ChannelMixTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A rate that fell because people came from other sources, while no source
/// got worse, is said as that and never as a worse page.
@Suite("Analytics · where people came from")
struct ChannelMixTests {
    private typealias Data = AnalyticsTestData

    private func part(_ key: String, now: (Int, Int), before: (Int, Int)) -> RatePart<String> {
        RatePart(key: key, count: now.0, total: now.1, previousCount: before.0, previousTotal: before.1)
    }

    private func dataset(now: [EngagementFact], before: [EngagementFact]) -> AnalyticsDataset {
        var dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal")
        dataset.sellsSubscriptions = false
        dataset.engagement = now + before + [Data.fact(back: 55, impressions: 1)]
        return dataset
    }

    // MARK: - The funnel

    /// Search and browse keep their rates; browse brings ten times as many
    /// people, and few of them open the page.
    @Test func moreBrowsingIsNoWorsePage() throws {
        let report = try #require(FunnelReport.make(dataset(
            now: [
                Data.fact(impressions: 10000, views: 600, downloads: 200),
                Data.fact(source: "App Store Browse", impressions: 20000, views: 200, downloads: 66),
            ],
            before: [
                Data.fact(back: 28, impressions: 10000, views: 600, downloads: 200),
                Data.fact(back: 28, source: "App Store Browse", impressions: 2000, views: 20, downloads: 7),
            ]
        ), days: 28))
        #expect(report.worstStep == nil)
        let mix = try #require(report.channelMix)
        #expect(mix.rate == .pageViews)
        #expect(mix.source == "App Store Browse")
        #expect(mix.isMore)
        #expect(mix.howSure == .sure)
        #expect(abs(mix.shareBefore - 2000.0 / 12000) < 0.001)
        #expect(abs(mix.shareNow - 20000.0 / 30000) < 0.001)
        #expect(report.callout.kind == .steady)
        #expect(report.callout.title == "The mix of sources changed, not the page")
        let rates = "\(AnalyticsText.percent(620.0 / 12000)) → \(AnalyticsText.percent(800.0 / 30000))"
        #expect(report.callout.text == "Page views per impression: \(rates). More came from Browse, where it’s lower. No source got worse.")
        #expect(report.callout.text.count <= 110)
        #expect(report.callout.actions == [.breakDown(.source)])
    }

    /// A link whose visitors download half the time ends: the page is the
    /// same for everyone else.
    @Test func aLinkThatEndedIsNamed() throws {
        let report = try #require(FunnelReport.make(dataset(
            now: [Data.fact(impressions: 10000, views: 600, downloads: 100)],
            before: [
                Data.fact(back: 28, impressions: 10000, views: 600, downloads: 100),
                Data.fact(back: 28, source: "App Referrer", views: 4000, downloads: 2000),
            ]
        ), days: 28))
        #expect(report.worstStep == nil)
        #expect(report.step(.downloads)?.comparison?.outcome == .same)
        let mix = try #require(report.channelMix)
        #expect(mix.rate == .downloads)
        #expect(mix.source == "App Referrer")
        #expect(!mix.isMore)
        #expect(mix.text.contains("Fewer came from App link, where it’s higher."))
    }

    /// Browse wasn't there before: compared with what was, nothing fell.
    @Test func aNewSourceIsNotAWorsePage() throws {
        let report = try #require(FunnelReport.make(dataset(
            now: [Data.fact(impressions: 10000, views: 600), Data.fact(source: "App Store Browse", impressions: 2000, views: 20)],
            before: [Data.fact(back: 28, impressions: 10000, views: 600)]
        ), days: 28))
        #expect(report.step(.pageViews)?.comparison?.outcome == .same)
        #expect(report.channelMix?.source == "App Store Browse")
        #expect(report.channelMix?.isMore == true)
    }

    @Test func aSourceThatGotWorseIsStillThePage() throws {
        let report = try #require(FunnelReport.make(dataset(
            now: [
                Data.fact(impressions: 10000, views: 450, downloads: 150),
                Data.fact(source: "App Store Browse", impressions: 20000, views: 200, downloads: 66),
            ],
            before: [
                Data.fact(back: 28, impressions: 10000, views: 600, downloads: 200),
                Data.fact(back: 28, source: "App Store Browse", impressions: 2000, views: 20, downloads: 7),
            ]
        ), days: 28))
        #expect(report.channelMix == nil)
        #expect(report.worstStep?.stage == .pageViews)
        #expect(report.callout.kind == .loss(.pageViews))
    }

    @Test func unknownPageDownloadsAreNoMix() throws {
        var data = dataset(
            now: [Data.fact(impressions: 10000, views: 600, downloads: 100)],
            before: [
                Data.fact(back: 28, impressions: 10000, views: 600, downloads: 100),
                Data.fact(back: 28, source: "App Referrer", views: 4000, downloads: 2000),
            ]
        )
        data.daysWithoutInputs = [Data.through.adding(-28)]
        #expect(try #require(FunnelReport.make(data, days: 28)).channelMix == nil)
    }

    // MARK: - The thresholds

    /// Search slipped a little, by chance; browse grew. Nearly half of the
    /// fall is the shift with 2,800 from browse, more than half with 2,900.
    @Test func theShiftHasToExplainHalfOfTheFall() {
        func mix(browse: Int) -> ChannelMix? {
            ChannelMix.make(.pageViews, parts: [
                part("App Store Search", now: (565, 10000), before: (600, 10000)),
                part("App Store Browse", now: (browse / 100, browse), before: (20, 2000)),
            ])
        }
        #expect(mix(browse: 2800) == nil)
        #expect(mix(browse: 2900)?.source == "App Store Browse")
    }

    @Test func theWholeRateHasToFallForSure() {
        func mix(browse: Int) -> ChannelMix? {
            ChannelMix.make(.pageViews, parts: [
                part("App Store Search", now: (575, 10000), before: (600, 10000)),
                part("App Store Browse", now: (browse / 100, browse), before: (20, 2000)),
            ])
        }
        #expect(mix(browse: 2700) == nil)
        #expect(mix(browse: 2800)?.howSure == .fairlySure)
        #expect(ChannelMix.make(.pageViews, parts: []) == nil)
    }

    /// Every source is another one: none can be said not to have got worse.
    @Test func withoutASourceInBothPeriodsNothingIsSaid() {
        #expect(ChannelMix.make(.downloads, parts: [
            part("App Store Browse", now: (20, 2000), before: (0, 0)), part("App Store Search", now: (0, 0), before: (600, 10000)),
        ]) == nil)
    }
}
