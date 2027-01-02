//
//  DaysWithoutPageDownloadsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Days an older Atlas read have no count of the downloads that never
/// opened the page. They're never compared with days that do: downloads per
/// page view is unknown there, said so, and every other number stays.
@MainActor
@Suite("Analytics · days without the page's downloads")
struct DaysWithoutPageDownloadsTests {
    private typealias Data = AnalyticsTestData

    private let period = AnalyticsPeriod(ending: Data.through, length: 28)
    private var unread: String { EngagementInputs.incompleteText }

    /// The same page both months; only the newer one knows that 1,000 of
    /// its 2,000 downloads never opened it.
    private func dataset(unreadBack: [Int], isUpToDate: Bool = false) -> AnalyticsDataset {
        var now = Data.fact(back: 5, impressions: 100_000, views: 5000, downloads: 2000)
        now.downloadsWithoutPage = unreadBack.contains(5) ? 0 : 1000
        var before = Data.fact(back: 33, impressions: 100_000, views: 5000, downloads: 2000)
        before.downloadsWithoutPage = unreadBack.contains(33) ? 0 : 1000
        var dataset = AnalyticsDataset(
            appID: Data.appID, appName: "Lumen Journal", engagement: [now, before, Data.fact(back: 70, impressions: 1)]
        )
        // A newest day: without it Apple's last three days start earlier and
        // a push 31 days back isn't over yet.
        if isUpToDate { dataset.engagement.append(Data.fact(impressions: 1)) }
        dataset.sellsSubscriptions = false
        dataset.daysWithoutInputs = Set(unreadBack.map { Data.through.adding(-$0) })
        return dataset
    }

    // MARK: - The funnel

    @Test func anEarlierMonthWithoutTheCountIsntComparedWithOneThatHasIt() throws {
        var data = dataset(unreadBack: [33])
        data.sellsSubscriptions = true
        let report = try #require(FunnelReport.make(data, days: 28))
        let downloads = try #require(report.step(.downloads))
        #expect(downloads.rate.fraction == 0.2)
        #expect(downloads.comparison == nil)
        #expect(report.lacksPageDownloads)
        #expect(report.worstStep == nil)
        #expect(report.callout.text == unread)
        // The rest still compares: downloads per impression, page views.
        #expect(report.impressionComparison?.outcome == .same)
        #expect(report.step(.pageViews)?.comparison?.outcome == .same)
    }

    @Test func thisMonthsRateIsADashAndTheDownloadsStay() throws {
        let report = try #require(FunnelReport.make(dataset(unreadBack: [5]), days: 28))
        #expect(report.step(.downloads)?.rate == .missing)
        #expect(report.step(.downloads)?.count == 2000)
        #expect(report.impressionRate.fraction == 0.02)
    }

    @Test func withEveryDayReadItComparesAgain() throws {
        let report = try #require(FunnelReport.make(dataset(unreadBack: []), days: 28))
        #expect(!report.lacksPageDownloads)
        #expect(report.step(.downloads)?.comparison?.outcome == .same)
        #expect(report.callout.text != unread)
    }

    @Test func theChartLeavesTheDayOutAndSaysWhy() throws {
        let data = dataset(unreadBack: [33])
        let report = try #require(FunnelReport.make(data, days: 28))
        let chart = FunnelChart.make(data, report: report, stage: .downloads, changes: [])
        #expect(chart.points.compactMap(\.value) == [0.2])
        #expect(chart.average == nil)
        #expect(chart.note == unread)
        #expect(FunnelChart.make(data, report: report, stage: .pageViews, changes: []).note == nil)
    }

    // MARK: - Break It Down and the two paths

    @Test func theTablesColumnIsADashThatSaysWhy() throws {
        let table = BreakdownTable.make(dataset(unreadBack: [5]), dimension: .territory, period: period, context: .empty)
        let row = try #require(table.row("US"))
        #expect(row.downloadRate == .missing)
        #expect(row.unknownText(.downloadRate) == unread)
        #expect(row.unknownText(.viewRate) == nil)
        #expect(row.viewRate.fraction == 0.05)
        #expect(table.footer.hasPrefix(unread))
        #expect(BreakdownTableView.totalText(.downloadRate, table.totals) == "—")
        // The month before doesn't matter to a table of this one.
        let read = BreakdownTable.make(dataset(unreadBack: [33]), dimension: .territory, period: period, context: .empty)
        #expect(read.row("US")?.downloadRate.fraction == 0.2)
        #expect(!read.footer.contains(unread))
    }

    @Test func theTwoPathsKeepTheirCountsAndLeaveOutTheShares() throws {
        let report = try #require(TwoPathReport.make(dataset(unreadBack: [5]), period: period))
        #expect(report.downloads == 2000)
        #expect(report.note.hasSuffix(unread))
        #expect(!report.details.contains { ["Straight from search", "From the page"].contains($0.label) })
        #expect(report.pageViewText == "· \(TwoPathText.percent(0.05)) of impressions")
        let read = try #require(TwoPathReport.make(dataset(unreadBack: []), period: period))
        #expect(read.details.contains { $0.label == "From the page" })
    }

    // MARK: - After Changes

    @Test func aPageTextPushedBetweenThemHasNoResult() throws {
        let data = dataset(unreadBack: [33], isUpToDate: true)
        let text = MeasuredChange(id: "t", date: Data.through.adding(-31).date, kind: .pageText, title: "Description", localeCodes: [])
        let result = try #require(ChangeResult.make(text, dataset: data, context: .empty))
        #expect(result.state == .final)
        #expect(result.main.isUnknown)
        #expect(result.main.before == .missing)
        #expect(result.main.after.fraction == 0.2)
        #expect(!result.main.comparison.outcome.isReal)
        #expect(result.statusText == "No data")
        #expect(result.unknownText == unread)
        #expect(ChangeStatus.make(text, result: result) == .noData)
        #expect(LastPushSummary.make(changes: [text], results: [text.id: result])?.status == "No data")
    }

    @Test func screenshotsKeepTheirOwnResult() throws {
        let data = dataset(unreadBack: [33], isUpToDate: true)
        let change = MeasuredChange(id: "s", date: Data.through.adding(-31).date, kind: .screenshots, title: "New screenshots", localeCodes: [])
        let result = try #require(ChangeResult.make(change, dataset: data, context: .empty))
        #expect(!result.main.isUnknown)
        #expect(result.statusText == result.main.comparison.outcome.verdict)
        #expect(result.others.first?.verdictText == "No data")
        #expect(result.unknownText == unread)
    }

    // MARK: - Is this you? and the assistant

    @Test func fewDownloadsIsNoSignWhileItIsntKnown() throws {
        var data = AnalyticsDataset(appID: Data.appID, appName: "Alba", engagement: [
            Data.fact(territory: "IT", impressions: 88, views: 26),
            Data.fact(territory: "US", impressions: 724, views: 27, downloads: 11),
        ])
        let known = try #require(OwnTrafficDetector.suspect(data, period: period, region: "IT", ratings: TerritoryRatings(), skip: []))
        #expect(known.fewDownloads)
        data.daysWithoutInputs = [Data.through]
        let unknown = try #require(OwnTrafficDetector.suspect(data, period: period, region: "IT", ratings: TerritoryRatings(), skip: []))
        #expect(!unknown.fewDownloads)
    }

    @Test func theAssistantIsToldNotToWorkItOut() {
        let now = dataset(unreadBack: [33]).totals(in: period)
        let before = dataset(unreadBack: [33]).totals(in: period.previous)
        #expect(AnalyticsMCPJSON.unknownNotes(now).isEmpty)
        let notes = AnalyticsMCPJSON.unknownNotes(now, before)
        #expect(notes.count == 1)
        #expect(notes.first?.stringValue?.contains("Don't work it out from downloads and pageViews") == true)
        #expect(AnalyticsMCPJSON.rate(before.rate(.downloads))["status"] == "missing")
        // Nothing downloaded from Apple yet isn't this.
        #expect(AnalyticsMCPJSON.unknownNotes(FunnelTotals(), nil).isEmpty)
    }
}
