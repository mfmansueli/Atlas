//
//  PriceResultsModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Results of Lumen Plus Annual's Oct 26, 2026 push (`SamplePricingResults`).
@MainActor
@Suite("PriceResultsModel")
struct PriceResultsModelTests {
    private let queue = ChangeQueue()

    private func model(services: SamplePricingServices = SamplePricingServices()) throws -> PriceResultsModel {
        try PriceResultsModel(appID: PricingModelFixtures.appID, product: PricingModelFixtures.annual(), services: services, queue: queue)
    }

    private var records: [PushRecord] {
        [SamplePricingResults.annualPush()].compactMap(\.self) + DebugWorkspace.pushRecords
    }

    @Test func noPushMeansNothingToCompare() async throws {
        let results = try model()
        await results.load(records: DebugWorkspace.pushRecords.filter { $0.appID != PricingModelFixtures.appID }, today: .now)
        #expect(results.state == .noChanges)
    }

    @Test func theFirstDayIsTooEarly() async throws {
        let results = try model()
        await results.load(records: records, today: PricingSampleData.pushDate)
        guard case let .tooEarly(changedOn, day, arrivesOn) = results.state else {
            Issue.record("Expected too early, got \(results.state)")
            return
        }
        #expect(try changedOn == #require(SamplePricingResults.annualPush()).date)
        #expect(day == 1)
        #expect(arrivesOn == PricingSampleData.date("2026-11-23"))
    }

    @Test func fourWeeksLaterTheTerritoriesCompare() async throws {
        let results = try model()
        await results.load(records: records, today: PricingSampleData.date("2026-11-23"))
        #expect(try results.state == .ready(changedOn: #require(SamplePricingResults.annualPush()).date))
        let summary = try #require(results.summary)
        // Only territories with 30 starts or more on each side count.
        #expect(results.results.count == summary.countedCount)
        #expect(results.results.allSatisfy { $0.before.starts >= 30 && $0.after.starts >= 30 })
        #expect(summary.countedCount + summary.tooLittleDataCount == summary.territoryCount)
        #expect(summary.betterCount >= 1)
        #expect(summary.worseCount >= 1)
        #expect(results.results.first { $0.territory.alpha2 == "BR" }?.verdict == .better)
        #expect(results.results.map(\.before.pageViews) == results.results.map(\.before.pageViews).sorted(by: >))
    }

    @Test func theLatestPushOfThisProductCounts() async throws {
        let results = try model()
        // Without the Oct 26 push, Jul 14's three territories are the latest.
        await results.load(records: DebugWorkspace.pushRecords, today: PricingSampleData.date("2026-11-23"))
        #expect(results.summary?.territoryCount == 3)
    }

    @Test func aKeyWithoutSalesCantCompare() async throws {
        let results = try model(services: SamplePricingServices(canReadSales: false))
        await results.load(records: records, today: PricingSampleData.date("2026-11-23"))
        guard case .salesUnavailable = results.state else {
            Issue.record("Expected sales unavailable, got \(results.state)")
            return
        }
    }

    @Test func aFailedReadSaysWhy() async throws {
        let results = try model(services: SamplePricingServices(error: .rateLimited))
        await results.load(records: records, today: PricingSampleData.date("2026-11-23"))
        guard case .failed = results.state else {
            Issue.record("Expected failure, got \(results.state)")
            return
        }
    }

    @Test func restoreQueuesTheOldPriceForReview() async throws {
        let results = try model()
        await results.load(records: records, today: PricingSampleData.date("2026-11-23"))
        let japan = try #require(results.results.first { $0.territory.alpha2 == "JP" })
        let brazil = try #require(results.results.first { $0.territory.alpha2 == "BR" })
        #expect(results.canRestore(japan))
        #expect(!results.canRestore(brazil))
        #expect(!results.isRestoreQueued("JPN"))

        results.restore("JPN")

        let change = try #require(queue.change(id: "price.\(SamplePricingCatalog.lumenAnnualID).JPN"))
        #expect(change.source == .restore)
        // The Oct 26 push's price, on the real grid since 267b0d28.
        #expect(change.oldValue == "¥4,750")
        #expect(change.newValue == "¥6,000")
        #expect(change.groupNote == PriceSchedule.immediate.note)
        #expect(results.isRestoreQueued("JPN"))
        #expect(queue.changes.count == 1)
    }
}
#endif
