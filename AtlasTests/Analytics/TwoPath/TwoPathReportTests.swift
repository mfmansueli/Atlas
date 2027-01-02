//
//  TwoPathReportTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Board 95: the two paths to a download on Alba's numbers (Fieldnote in
/// the DEBUG data), Nov 6–27: 837 impressions, 84 page views, 28
/// downloads, 9 straight from search or browse.
@MainActor
@Suite("Analytics · the two paths to a download")
struct TwoPathReportTests {
    private typealias Data = AnalyticsTestData

    private var alba: TwoPathReport {
        get throws {
            let store = DebugTwoPathData.store()
            let app = try #require(DebugFixtures.apps.first { $0.id == DebugFixtures.AppID.fieldnote })
            let dataset = store.dataset(for: app, sellsSubscriptions: false)
            let last = try #require(dataset.through)
            return try #require(TwoPathReport.make(dataset, period: AnalyticsPeriod(first: last.adding(-27), last: last)))
        }
    }

    @Test func albasNumbersSplitIntoThePageAndStraightFromResults() throws {
        let report = try alba
        #expect(report.impressions == 837)
        #expect(report.pageViews == 84)
        #expect(report.downloads == 28)
        #expect(report.straight == 9)
        #expect(report.fromPage == 19)
        #expect(report.pageShare == 19.0 / 28.0)
        #expect(!report.isTooFew)
        #expect(report.title == "Search: 1 in 58 impressions became a download")
        #expect(report.why == "9 of 28 downloads came straight from search or browse, without opening the page.")
        #expect(report.downloadsDetail == "19 from the page · 9 without it")
        // 57 of 837: the 27 page views from links have no impression.
        #expect(report.pageViewText == "· \(TwoPathText.percent(57.0 / 837)) of impressions")
        #expect(report.impressionsDetail.contains("Search"))
        #expect(report.impressionsDetail.contains("Browse"))
    }

    @Test func eachSourceKeepsItsOwnRate() throws {
        let report = try alba
        #expect(report.rows.map(\.source) == [.search, .appReferrer, .browse, .webReferrer])
        let search = try #require(report.row(.search))
        #expect(search.impressions == 812)
        #expect(search.downloads == 14)
        #expect(search.cell.text == "\(0.017.formatted(.percent.precision(.fractionLength(1)))) · 1 in 58")
        // Browse: 1 download of 25 impressions is a bound, Too few.
        let browse = try #require(report.row(.browse))
        #expect(browse.cell.isTooFew)
        // Links start at the page: no broken rate.
        let referrer = try #require(report.row(.appReferrer))
        #expect(referrer.cell == .noImpressions(pageDownloads: 11, pageViews: 24))
        #expect(referrer.cell.text == "No impressions")
        #expect(referrer.cell.hint == "11 of 24 page views downloaded")
        #expect(report.total.cell == .notARate(sourcesWithout: 2))
        #expect(report.total.cell.hint == "Not a rate: 2 sources have no impressions")
    }

    @Test func theNewestThreeDaysAreHatched() throws {
        let report = try alba
        #expect(report.days.count == 22, "From the first day of data, Nov 6")
        let arriving = report.days.map(\.isArriving)
        #expect(arriving.suffix(3) == [true, true, true])
        #expect(!arriving.dropLast(3).contains(true))
        #expect(report.days.reduce(0) { $0 + $1.fromPage } == 19)
        #expect(report.days.reduce(0) { $0 + $1.straight } == 9)
        #expect(report.arrivingText?.hasSuffix("still arriving") == true)
        #expect(report.sourcesNote != nil)
        #expect(report.details.contains { $0.label == "Late data" })
    }

    @Test func aHandfulOfDownloadsIsTooFewForRates() throws {
        let dataset = AnalyticsDataset(
            appID: Data.appID, appName: "Parcel", engagement: [Data.fact(impressions: 80, views: 4, downloads: 3)]
        )
        let report = try #require(TwoPathReport.make(dataset, period: AnalyticsPeriod(first: Data.through.adding(-27), last: Data.through)))
        #expect(report.isTooFew)
        #expect(TwoPathState.make(report: report, isLoading: false) == .tooFew(appName: "Parcel", downloads: 3))
        #expect(TwoPathState.make(report: nil, isLoading: true) == .loading)
        #expect(TwoPathState.make(report: nil, isLoading: false) == nil)
    }

    @Test func noStorePageDataNoReport() {
        let dataset = AnalyticsDataset(appID: Data.appID, appName: "Empty")
        #expect(TwoPathReport.make(dataset, period: AnalyticsPeriod(first: Data.through.adding(-6), last: Data.through)) == nil)
    }

    @Test func straightDownloadsNeverExceedDownloads() throws {
        var fact = Data.fact(impressions: 400, views: 20, downloads: 10)
        fact.downloadsWithoutPage = 25
        let dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen", engagement: [fact])
        let report = try #require(TwoPathReport.make(dataset, period: AnalyticsPeriod(first: Data.through.adding(-6), last: Data.through)))
        #expect(report.straight == 10)
        #expect(report.fromPage == 0)
    }

    @Test func aSourceIsJudgedOnlyAgainstItself() throws {
        let dataset = AnalyticsDataset(
            appID: Data.appID, appName: "Lumen",
            engagement: [
                Data.fact(impressions: 10000, views: 600, downloads: 400),
                Data.fact(back: 28, impressions: 10000, views: 600, downloads: 200),
                Data.fact(source: "App Referrer", views: 300, downloads: 100),
            ]
        )
        let period = AnalyticsPeriod(first: Data.through.adding(-27), last: Data.through)
        let previous = AnalyticsPeriod(first: period.first.adding(-28), last: period.first.adding(-1))
        let report = try #require(TwoPathReport.make(dataset, period: period, previous: previous))
        #expect(report.row(.search)?.verdict == .better)
        #expect(report.row(.appReferrer)?.verdict == nil)
    }
}
#endif
