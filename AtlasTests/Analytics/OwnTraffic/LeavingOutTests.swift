//
//  LeavingOutTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Leave Italy Out (board 96): every Atlas total, finding and result
/// counts without it; Apple's data is untouched; the answer is kept per
/// app; Break It Down still shows the row, greyed; MCP is told.
@MainActor
@Suite("Analytics · leaving a territory out")
struct LeavingOutTests {
    private typealias Data = AnalyticsTestData
    private typealias AppIDs = DebugFixtures.AppID

    private let app = StoreApp(id: AnalyticsTestData.appID, name: "Alba", bundleID: "dev.northpier.alba")

    private var dataset: AnalyticsDataset {
        AnalyticsDataset(
            appID: Data.appID, appName: "Alba",
            engagement: [
                Data.fact(territory: "IT", impressions: 88, views: 26, downloads: 3),
                Data.fact(territory: "US", impressions: 402, views: 13, downloads: 6),
            ],
            subscribers: [
                SubscriberFact(day: Data.through, appID: Data.appID, subscription: "Annual", territory: "IT", charges: 2, refunds: 0, proceeds: 40),
            ]
        )
    }

    @Test func theDatasetCountsWithoutItAndKeepsItApart() {
        let without = dataset.leavingOut(["IT"])
        #expect(without.leftOut == ["IT"])
        #expect(without.hasLeftOut)
        #expect(without.leftOutNames == "Italy")
        #expect(without.engagement.map(\.territory) == ["US"])
        #expect(without.leftOutEngagement.map(\.territory) == ["IT"])
        #expect(without.subscribers.isEmpty)
        #expect(dataset.leavingOut([]).engagement.count == 2)
    }

    @Test func theStoreKeepsTheAnswerPerAppAndAcrossLaunches() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "analytics-traffic-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = AnalyticsStore(directory: directory)
        first.load(appID: app.id, record: AnalyticsAppRecord(askedOn: Data.through.date), archive: EngagementArchive(facts: dataset.engagement))
        first.updateTraffic({ $0.leaveOut("IT") }, for: app.id)
        #expect(first.dataset(for: app, sellsSubscriptions: false).engagement.map(\.territory) == ["US"])
        #expect(first.fullDataset(for: app, sellsSubscriptions: false).engagement.count == 2, "Apple's numbers are untouched")
        #expect(first.traffic(for: "other").isEmpty)

        let second = AnalyticsStore(directory: directory)
        #expect(second.traffic(for: app.id).leftOut == ["IT"])
        second.updateTraffic({ $0.includeAgain("IT") }, for: app.id)
        #expect(second.settings.traffic == nil, "Nothing left to keep")
    }

    @Test func breakItDownGreysTheRowInsteadOfHidingIt() {
        let without = dataset.leavingOut(["IT"])
        let period = AnalyticsPeriod(first: Data.through.adding(-27), last: Data.through)
        let table = BreakdownTable.make(without, dimension: .territory, period: period, context: AnalyticsContext())
        #expect(table.rows.map(\.id) == ["US"])
        #expect(table.leftOut.map(\.id) == ["IT"])
    }

    @Test func aLeftOutRowNeverHasTheIdentityOfTheRowThatCounts() throws {
        let period = AnalyticsPeriod(first: Data.through.adding(-27), last: Data.through)
        let all = BreakdownTable.make(dataset, dimension: .territory, period: period, context: AnalyticsContext())
        let without = BreakdownTable.make(dataset.leavingOut(["IT"]), dimension: .territory, period: period, context: AnalyticsContext())
        let row = try #require(without.leftOut.first)
        #expect(all.rows.contains { $0.id == row.id })
        #expect(!all.rows.contains { $0.id == row.leftOutID })
    }

    @Test func mcpToolsSayWhatIsLeftOut() {
        let without = dataset.leavingOut(["IT"])
        #expect(AnalyticsMCPJSON.leftOut(without) == [["territory": "IT", "name": "Italy"]])
        #expect(AnalyticsMCPJSON.leftOut(dataset) == [])
        #expect(AnalyticsMCPJSON.leftOutNote(without)?.contains("Italy (IT)") == true)
        #expect(AnalyticsMCPJSON.leftOutNote(dataset) == nil)
    }

    // MARK: - The view model

    private func model(store: AnalyticsStore = DebugTwoPathData.store()) throws -> AnalyticsViewModel {
        let app = try #require(DebugFixtures.apps.first { $0.id == AppIDs.fieldnote })
        let model = AnalyticsViewModel(app: app, store: store, services: SampleAnalyticsServices())
        model.configure(sellsSubscriptions: false, changes: [])
        model.macRegion = "IT"
        model.territoryRatings = DebugTwoPathData.italianRatings
        return model
    }

    @Test func italyIsAskedAboutOnAlbasNumbers() throws {
        let model = try model()
        #expect(model.twoPath?.downloads == 28)
        #expect(model.ownTraffic?.territory == "IT")
        #expect(model.ownTraffic?.sureness == .fairlySure)
        model.macRegion = nil
        model.territoryRatings = TerritoryRatings()
        #expect(model.ownTraffic == nil)
    }

    @Test func leaveOutRecalculatesWithAToastAndUndo() throws {
        let model = try model()
        model.leaveOut("IT")
        #expect(model.traffic.leftOut == ["IT"])
        #expect(model.recalculation == .recalculating("IT"))
        #expect(model.toast?.canUndo == true)
        model.finishRecalculating("IT")
        #expect(model.recalculation == .idle)
        #expect(model.dataset.leftOut == ["IT"])
        #expect(model.twoPath?.impressions == 837 - 88)
        #expect(model.ownTraffic == nil)
        #expect(model.periodStatusText?.hasPrefix("Italy left out") == true)

        model.undoToast()
        #expect(model.toast == nil)
        #expect(model.traffic.leftOut.isEmpty)
        #expect(model.twoPath?.impressions == 837)
    }

    @Test func cancelKeepsItIn() throws {
        let model = try model()
        model.leaveOut("IT")
        model.cancelLeavingOut()
        #expect(model.traffic.leftOut.isEmpty)
        #expect(model.recalculation == .idle)
        #expect(model.toast == nil)
    }

    @Test func realTrafficIsNeverAskedAgainUntilUndone() throws {
        let model = try model()
        model.keepIn("IT")
        #expect(model.ownTraffic == nil)
        #expect(model.traffic.keptIn == ["IT"])
        #expect(model.toast?.text.contains("won’t ask again") == true)
        model.undoToast()
        #expect(model.ownTraffic?.territory == "IT")
    }

    @Test func factsWithoutTerritoriesCantBeSplit() {
        let period = AnalyticsPeriod(first: Data.through.adding(-6), last: Data.through)
        let noTerritory = AnalyticsDataset(appID: Data.appID, appName: "Alba", engagement: [Data.fact(territory: "", impressions: 100)])
        #expect(!LeftOutRecalculation.canSplit(noTerritory, period: period))
        #expect(LeftOutRecalculation.canSplit(dataset, period: period))
        #expect(LeftOutRecalculation.failed("IT", period: period).failureTitle == "Couldn’t recalculate without Italy.")
    }
}
#endif
