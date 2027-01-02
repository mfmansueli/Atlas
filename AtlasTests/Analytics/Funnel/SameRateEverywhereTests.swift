//
//  SameRateEverywhereTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// One definition per rate: page views per impression leaves out the page
/// views from links, downloads per page view leaves out the downloads
/// straight from search, and the funnel, Break It Down, the two paths, the
/// charts, After Changes and the assistant give the same number.
@MainActor
@Suite("Analytics · the same rate everywhere")
struct SameRateEverywhereTests {
    private typealias Data = AnalyticsTestData

    private let period = AnalyticsPeriod(ending: Data.through, length: 28)

    /// A fact whose `straight` downloads never opened the page.
    private func fact(
        back: Int = 5, territory: String = "US", source: String = "App Store Search", impressions: Int = 0, views: Int = 0, downloads: Int = 0,
        straight: Int = 0
    ) -> EngagementFact {
        var fact = Data.fact(back: back, territory: territory, source: source, impressions: impressions, views: views, downloads: downloads)
        fact.downloadsWithoutPage = straight
        return fact
    }

    private func dataset(_ facts: [EngagementFact]) -> AnalyticsDataset {
        var dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal", engagement: facts)
        dataset.sellsSubscriptions = false
        return dataset
    }

    /// 12,000 impressions → 1,000 page views (320 from links) → 270
    /// downloads (70 straight from results).
    private var lumen: AnalyticsDataset {
        dataset([
            fact(impressions: 10000, views: 600, downloads: 150, straight: 60),
            fact(source: "App Store Browse", impressions: 2000, views: 80, downloads: 30, straight: 10),
            fact(territory: "DE", source: "App Referrer", views: 320, downloads: 90),
            fact(back: 60, impressions: 1),
        ])
    }

    // MARK: - One number in every place

    @Test func theFunnelTheTablesTotalAndTheTwoPathsGiveTheSamePageViewRate() throws {
        let rate = 680.0 / 12000
        let report = try #require(FunnelReport.make(lumen, days: 28))
        #expect(report.step(.pageViews)?.rate.measured?.count == 680)
        #expect(report.step(.pageViews)?.rate.fraction == rate)
        for dimension in [BreakdownDimension.territory, .source, .device] {
            let table = BreakdownTable.make(lumen, dimension: dimension, period: period, context: .empty)
            #expect(table.totals.fraction(.pageViews) == rate, "\(dimension)")
            #expect(BreakdownTableView.totalText(.viewRate, table.totals) == AnalyticsText.percent(rate), "\(dimension)")
        }
        let paths = try #require(TwoPathReport.make(lumen, period: period))
        #expect(paths.totals.fraction(.pageViews) == rate)
        #expect(paths.pageViewText == "· \(TwoPathText.percent(rate)) of impressions")
        // Only the rate leaves the links out: the count beside it has them.
        #expect(paths.pageViews == 1000)
        #expect(report.step(.pageViews)?.count == 1000)
    }

    @Test func theyGiveTheSameDownloadRateToo() throws {
        let report = try #require(FunnelReport.make(lumen, days: 28))
        #expect(report.step(.downloads)?.rate.measured?.count == 200)
        #expect(report.step(.downloads)?.rate.measured?.total == 1000)
        // Every download stays in the count and in downloads per impression.
        #expect(report.step(.downloads)?.count == 270)
        #expect(report.impressionRate.fraction == 180.0 / 12000)
        let table = BreakdownTable.make(lumen, dimension: .source, period: period, context: .empty)
        #expect(BreakdownTableView.totalText(.downloadRate, table.totals) == AnalyticsText.percent(0.2))
        #expect(BreakdownTableView.totalText(.downloads, table.totals) == AnalyticsText.count(270))
        let paths = try #require(TwoPathReport.make(lumen, period: period))
        #expect(paths.totals.pageDownloads == paths.fromPage)
        let fromThePage = try #require(paths.details.first { $0.label == "From the page" })
        #expect(fromThePage.value == "200 of \(AnalyticsText.count(1000)) page views: \(TwoPathText.percent(0.2))")
    }

    // MARK: - Rows

    @Test func aRowsRatesLeaveOutLinksAndDownloadsStraightFromSearch() throws {
        var facts = lumen.engagement
        facts.append(fact(source: "Web Referrer", views: 400, downloads: 40))
        let table = BreakdownTable.make(dataset(facts), dimension: .territory, period: period, context: .empty)
        let unitedStates = try #require(table.row("US"))
        #expect(unitedStates.totals.pageViews == 1080)
        #expect(unitedStates.viewRate.measured?.count == 680)
        #expect(unitedStates.viewRate.measured?.total == 12000)
        #expect(unitedStates.downloadRate.measured?.count == 150)
        #expect(unitedStates.downloadRate.measured?.total == 1080)
        // Germany came only from links: a dash, never 320 of 0.
        #expect(table.row("DE")?.viewRate == .missing)
        #expect(table.row("DE")?.downloadRate.measured?.count == 90)
    }

    @Test func linksNeverMakeACountryLookBetterThanTheRest() {
        let table = BreakdownTable.make(
            dataset([
                fact(territory: "US", impressions: 10000, views: 500),
                fact(territory: "DE", impressions: 10000, views: 500),
                fact(territory: "DE", source: "App Referrer", views: 900),
            ]),
            dimension: .territory, period: period, context: .empty
        )
        #expect(table.row("DE")?.viewRate.fraction == 0.05)
        #expect(table.row("DE")?.viewRate.measured?.reference == 0.05)
        #expect(table.row("DE")?.viewRate.measured?.standing != .better)
        #expect(table.row("US")?.viewRate.measured?.standing != .worse)
    }

    @Test func aRowsLineLeavesOutLinks() throws {
        let facts = (0..<100).flatMap { back in
            [
                fact(back: back, territory: "DE", impressions: 100, views: 5),
                fact(back: back, territory: "DE", source: "Web Referrer", views: 50),
            ]
        }
        let trend = try #require(BreakdownRowTrend.make(dataset(facts), filter: FactFilter(territories: ["DE"])))
        #expect(trend.points.allSatisfy { abs(($0.rate ?? 0) - 0.05) < 0.0001 })
        #expect(abs((trend.average ?? 0) - 0.05) < 0.0001)
    }

    // MARK: - More downloads than page views

    @Test func downloadsStraightFromSearchDontPassThePageViews() throws {
        let report = try #require(FunnelReport.make(
            dataset([fact(impressions: 9000, views: 200, downloads: 312, straight: 262), fact(back: 60, impressions: 1)]), days: 28
        ))
        let downloads = try #require(report.step(.downloads))
        #expect(downloads.count == 312)
        #expect(downloads.rate.fraction == 0.25)
        #expect(FunnelStepSummary.make(downloads, isNew: false).sentence == "\(AnalyticsText.percent(0.25)) of page views downloaded")
    }

    /// The page opened last week, the download today.
    @Test func moreDownloadsFromThePageThanPageViewsIsNoShare() throws {
        let report = try #require(FunnelReport.make(
            dataset([fact(impressions: 9000, views: 280, downloads: 400, straight: 88), fact(back: 60, impressions: 1)]), days: 28
        ))
        let downloads = try #require(report.step(.downloads))
        #expect(downloads.rate == .moreThanTotal(count: 312, total: 280))
        #expect(FunnelStepSummary.make(downloads, isNew: false).sentence == "312 downloads from the page, more than the 280 page views")
    }

    @Test func moreWithoutAPageThanDownloadsIsNoneFromThePage() {
        let totals = dataset([fact(impressions: 400, views: 40, downloads: 10, straight: 25)]).totals(in: period)
        #expect(totals.pageDownloads == 0)
        #expect(totals.rateCount(.downloads) == 0)
    }

    // MARK: - Against before

    /// Twice the downloads straight from search, the same from the page:
    /// the page didn't get better.
    @Test func moreGetTapsInTheResultsArentABetterPage() throws {
        let data = dataset([
            fact(impressions: 100_000, views: 5000, downloads: 2000, straight: 1000),
            fact(source: "App Store Browse", impressions: 10000, views: 500, downloads: 100),
            fact(back: 33, impressions: 100_000, views: 5000, downloads: 1500, straight: 500),
            fact(back: 33, source: "App Store Browse", impressions: 10000, views: 500, downloads: 100),
            fact(back: 70, impressions: 1),
            // The 28 days after the change count up to the last day Apple
            // has finished.
            fact(back: 0, impressions: 1),
        ])
        let report = try #require(FunnelReport.make(data, days: 28))
        #expect(report.step(.downloads)?.comparison?.outcome == .same)
        let text = MeasuredChange(id: "t", date: Data.through.adding(-31).date, kind: .pageText, title: "Description", localeCodes: [])
        let result = try #require(ChangeResult.make(text, dataset: data, context: .empty))
        #expect(result.main.before.measured?.count == 1100)
        #expect(result.main.after.measured?.count == 1100)
        #expect(result.main.comparison.outcome == .same)
        #expect(result.unknownText == nil)
        // The chart draws the rate the result gives.
        let chart = try #require(ChangeChart.make(result, dataset: data, context: .empty))
        #expect(chart.points.compactMap(\.value) == [0.2, 0.2])
    }

    @Test func theDailyChartCountsAsTheFunnelDoes() throws {
        var data = lumen
        data.sellsSubscriptions = true
        data.events = [
            Data.event(.trialStart, 40, back: 5), Data.event(.paidFromTrial, 6, back: 5, periods: 1),
            Data.event(.cancellation, 6, back: 5, periods: 0, reason: "Canceled"), Data.event(.paidStart, 9, back: 5, periods: 1),
        ]
        let report = try #require(FunnelReport.make(data, days: 28))
        func day(_ stage: FunnelStage) -> Double? {
            FunnelChart.make(data, report: report, stage: stage, changes: []).points.first { $0.day == Data.through.adding(-5) }?.value
        }
        #expect(day(.pageViews) == 680.0 / 12000)
        #expect(day(.downloads) == 0.2)
        #expect(day(.paid) == 0.5, "Paid of the trials that ended, never the direct purchases")
        for stage in FunnelStage.allCases where stage.previous != nil {
            #expect(day(stage) == report.totals.fraction(stage), "\(stage)")
        }
    }

    // MARK: - Is this you?

    /// Italy's 8 downloads tapped Get in search: none came from its pages.
    @Test func aCountryThatOnlyTapsGetInSearchDownloadsNothingFromItsPage() throws {
        let data = dataset([
            fact(territory: "IT", impressions: 88, views: 26, downloads: 8, straight: 8),
            fact(territory: "US", impressions: 724, views: 27, downloads: 11),
        ])
        let suspect = try #require(OwnTrafficDetector.suspect(data, period: period, region: "IT", ratings: TerritoryRatings(), skip: []))
        #expect(suspect.downloads == 0)
        #expect(suspect.restDownloads == 11)
        #expect(suspect.fewDownloads)
    }
}
