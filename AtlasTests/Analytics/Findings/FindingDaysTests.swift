//
//  FindingDaysTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Before 28 days, the findings with nothing to compare count the complete
/// days there are, from a full week, and say how many.
@Suite("Analytics · findings before 28 days")
struct FindingDaysTests {
    private typealias Data = AnalyticsTestData

    /// `days` days of data ending today: the same traffic every day, with
    /// Germany downloading a quarter as often as the United States.
    private func dataset(days: Int) -> AnalyticsDataset {
        var dataset = AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal")
        for back in 0..<days {
            dataset.engagement.append(Data.fact(back: back, territory: "US", impressions: 5000, views: 300, downloads: 100))
            dataset.engagement.append(Data.fact(back: back, territory: "DE", impressions: 2000, views: 120, downloads: 10))
            dataset.engagement.append(Data.fact(back: back, territory: "IN", impressions: 20, views: 1))
            dataset.events.append(Data.event(.trialStart, 5, back: back))
            dataset.events.append(Data.event(.cancellation, 3, back: back, periods: 0, reason: "Canceled"))
            dataset.events.append(Data.event(.paidFromTrial, 2, back: back, periods: 1))
        }
        return dataset
    }

    private var context: AnalyticsContext {
        var context = AnalyticsContext(
            primaryLocale: StoreLocaleCatalog.locale(code: "en-US"), pageLocales: ["en-US", "de-DE"].compactMap(StoreLocaleCatalog.locale(code:))
        )
        context.liveRetentionMessages = 0
        return context
    }

    private func ids(days: Int) -> [String] {
        FindingRules.findings(dataset(days: days), context: context).map(\.id)
    }

    // MARK: - The days

    @Test func aWeekOfCompleteDaysIsEnough() throws {
        // The newest three are still arriving.
        #expect(dataset(days: 9).findingPeriod == nil)
        let first = try #require(dataset(days: 10).findingPeriod)
        #expect(first.length == 7)
        #expect(first.last == Data.through.adding(-3))
        #expect(dataset(days: 27).findingPeriod?.length == 24)
        // From 28 on, the same days every view counts.
        #expect(dataset(days: 28).findingPeriod == AnalyticsPeriod(ending: Data.through, length: 28))
        #expect(dataset(days: 60).findingPeriod == AnalyticsPeriod(ending: Data.through, length: 28))
        #expect(AnalyticsDataset(appID: Data.appID, appName: "Lumen").findingPeriod == nil)
    }

    @Test func aDayWhoseFileNeverCameDoesntCount() {
        var dataset = dataset(days: 10)
        dataset.engagement.removeAll { $0.day == Data.through.adding(-5) }
        #expect(dataset.missingEngagementDays == [Data.through.adding(-5)])
        #expect(dataset.findingPeriod == nil)
        var longer = self.dataset(days: 11)
        longer.engagement.removeAll { $0.day == Data.through.adding(-5) }
        #expect(longer.findingPeriod?.length == 8)
    }

    // MARK: - What's said

    @Test func theRulesWithNothingToCompareSayHowManyDays() throws {
        let findings = FindingRules.findings(dataset(days: 15), context: context)
        let germany = try #require(findings.first { $0.id == "territory.downloads.DE" })
        // 12 days: 120 downloads, about 480 at the others' rate.
        #expect(germany.size?.unit == .downloads)
        #expect(germany.numbers.last == FindingNumber(label: "At stake, a month", value: "about \(AnalyticsText.count(900)) downloads"))
        let hindi = try #require(findings.first { $0.id == "language.IN.hi" })
        #expect(hindi.why.hasPrefix("It saw the app 240 times in 12 days,"))
        #expect(hindi.numbers.first?.label == "Impressions, 12 days")
        let early = try #require(findings.first { $0.id == "retention.early" })
        #expect(early.numbers.first == FindingNumber(label: "Cancellations, 12 days", value: "36"))
        // The ones that compare still wait.
        #expect(!findings.contains { $0.id.hasPrefix("step.") || $0.id.hasPrefix("impressions.") })
    }

    @Test func withTwentyEightDaysTheySayTwentyEight() {
        let findings = FindingRules.findings(dataset(days: 28), context: context)
        #expect(findings.first { $0.id == "retention.early" }?.numbers.first?.label == "Cancellations, 28 days")
        #expect(findings.first { $0.id == "language.IN.hi" }?.numbers.first?.label == "Impressions, 28 days")
    }

    @Test func underAWeekNothingIsSaid() {
        #expect(ids(days: 9).isEmpty)
        #expect(ids(days: 10).contains("territory.downloads.DE"))
    }

    // MARK: - Sales read on other days

    private func read(_ backs: some Sequence<Int>) -> Set<AnalyticsDay> {
        Set(backs.map { Data.through.adding(-$0) })
    }

    /// The store page's reports have just begun; the sales go back a year.
    @Test func salesCountTheirOwnDays() {
        var dataset = dataset(days: 9)
        #expect(dataset.salesFindingPeriod == nil)
        dataset.salesDays = read(0..<200)
        #expect(dataset.salesFindingPeriod == AnalyticsPeriod(ending: Data.through, length: 28))
        #expect(dataset.startsFindingPeriod == nil, "Downloads are only known for 9 days")
    }

    @Test func daysWhoseSalesWerentReadArentCounted() {
        var dataset = dataset(days: 60)
        dataset.salesDays = read(1..<11)
        #expect(dataset.salesFindingPeriod == AnalyticsPeriod(ending: Data.through.adding(-1), length: 10))
        #expect(dataset.startsFindingPeriod == AnalyticsPeriod(ending: Data.through.adding(-1), length: 10))
        dataset.salesDays = read(1..<7)
        #expect(dataset.salesFindingPeriod == nil)
        // A gap ends the run.
        dataset.salesDays = read(Array(0..<8) + Array(9..<60))
        #expect(dataset.salesFindingPeriod?.length == 8)
        // Every day read: the days the screen shows.
        dataset.salesDays = read(0..<60)
        #expect(dataset.salesFindingPeriod == dataset.findingPeriod)
        // Not known: every day counts.
        dataset.salesDays = nil
        #expect(dataset.salesFindingPeriod == dataset.findingPeriod)
    }
}
