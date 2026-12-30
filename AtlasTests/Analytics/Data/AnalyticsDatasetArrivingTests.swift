//
//  AnalyticsDatasetArrivingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple completes a day within three days: the newest three are still
/// arriving. And the Get taps, read beside the funnel, say when some days
/// weren't read for them.
@MainActor
@Suite("Analytics · days still arriving and Get taps")
struct AnalyticsDatasetArrivingTests {
    private typealias Data = AnalyticsTestData

    private var dataset: AnalyticsDataset {
        var search = Data.fact(back: 0, impressions: 200, views: 10, downloads: 6)
        search.getTapsFromResults = 4
        search.getTapsOnPage = 2
        search.downloadsWithoutPage = 3
        search.mediaViews = 5
        search.uniqueImpressions = 180
        search.uniquePageViews = 9
        return AnalyticsDataset(
            appID: Data.appID, appName: "Lumen", engagement: [search, Data.fact(back: 10, impressions: 100, views: 5)]
        )
    }

    @Test func theNewestThreeDaysAreStillArriving() throws {
        let arriving = try #require(dataset.arriving)
        #expect(arriving.first == Data.through.adding(-2))
        #expect(arriving.last == Data.through)
        #expect(dataset.settledThrough == Data.through.adding(-3))
        #expect(dataset.isArriving(Data.through.adding(-2)))
        #expect(!dataset.isArriving(Data.through.adding(-3)))
        #expect(AnalyticsDataset(appID: "1", appName: "Empty").arriving == nil)
    }

    @Test func totalsCarryTheInputs() throws {
        let period = AnalyticsPeriod(ending: Data.through, length: 28)
        let inputs = try #require(dataset.totals(in: period).inputs)
        #expect(inputs.getTapsFromResults == 4)
        #expect(inputs.getTapsOnPage == 2)
        #expect(inputs.downloadsWithoutPage == 3)
        #expect(inputs.mediaViews == 5)
        #expect(inputs.uniqueImpressions == 180)
        #expect(inputs.isComplete)
        // A day an older Atlas read: the period's inputs aren't complete.
        var older = dataset
        older.daysWithoutInputs = [Data.through.adding(-10)]
        #expect(older.totals(in: period).inputs?.isComplete == false)
        #expect(older.totals(in: AnalyticsPeriod(ending: Data.through, length: 7)).inputs?.isComplete == true)
        // No store-page data: no inputs.
        var waiting = dataset
        waiting.engagementState = .waiting(asked: nil)
        #expect(waiting.totals(in: period).inputs == nil)
    }

    @Test func theMCPWritesTheInputsOrSaysTheyreNotRead() {
        let complete = AnalyticsMCPJSON.inputs(EngagementInputs(getTapsFromResults: 4, getTapsOnPage: 2, downloadsWithoutPage: 3))
        #expect(complete["getTaps"]?["straightFromResults"] == .int(4))
        #expect(complete["getTaps"]?["fromThePage"] == .int(2))
        #expect(complete["downloadsWithoutPage"] == .int(3))
        let partial = AnalyticsMCPJSON.inputs(EngagementInputs(getTapsFromResults: 4, isComplete: false))
        #expect(partial["getTaps"] == .null)
        #expect(partial["note"]?.stringValue?.contains("the next refresh reads them again") == true)
        #expect(AnalyticsMCPJSON.arriving(dataset)["from"] == .string(Data.through.adding(-2).iso))
    }

    @Test func theNoteSaysUpToThreeDaysAndOnlyDetailedRowsAreLeftOut() {
        let arriving = AnalyticsMCPContext.arrivingNote(dataset)
        #expect(arriving.contains("up to three days"))
        #expect(arriving.contains(Data.through.adding(-2).iso))
        #expect(!arriving.contains("1 to 2"))
        #expect(AnalyticsMCPContext.privacyNote.contains("Standard reports (territory, source, device) count everyone"))
        #expect(AnalyticsMCPContext.privacyNote.contains("±2"))
    }
}
