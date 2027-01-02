//
//  FindingZerosTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A zero is said when so many people came that it's hardly chance, and only
/// over days that were read.
@Suite("Analytics · steps nobody passes")
struct FindingZerosTests {
    private typealias Data = AnalyticsTestData

    /// 28 days and more of an app with `downloads` and nobody subscribing.
    private func dataset(impressions: Int = 40000, views: Int = 2000, downloads: Int = 800) -> AnalyticsDataset {
        AnalyticsDataset(
            appID: Data.appID, appName: "Lumen Journal",
            engagement: [Data.fact(impressions: impressions, views: views, downloads: downloads), Data.fact(back: 40, impressions: 1)]
        )
    }

    private func zeros(_ dataset: AnalyticsDataset) -> [AnalyticsFinding] {
        FindingRules.zeros(dataset, now: .now)
    }

    // MARK: - When a zero means something

    @Test func eachStepNeedsEnoughPeople() throws {
        let trials = try #require(FindingRules.zeroShare(.trials))
        #expect(FindingRules.zeroSureness(of: 148, share: trials) == nil)
        #expect(FindingRules.zeroSureness(of: 149, share: trials) == .fairlySure)
        #expect(FindingRules.zeroSureness(of: 262, share: trials) == .fairlySure)
        #expect(FindingRules.zeroSureness(of: 263, share: trials) == .sure)
        let views = try #require(FindingRules.zeroShare(.pageViews))
        #expect(FindingRules.zeroSureness(of: 298, share: views) == nil)
        #expect(FindingRules.zeroSureness(of: 299, share: views) == .fairlySure)
        let paid = try #require(FindingRules.zeroShare(.paid))
        #expect(FindingRules.zeroSureness(of: 28, share: paid) == nil)
        #expect(FindingRules.zeroSureness(of: 29, share: paid) == .fairlySure)
        #expect(FindingRules.zeroSureness(of: 50, share: paid) == .fairlySure)
        #expect(FindingRules.zeroSureness(of: 51, share: paid) == .sure)
        #expect(FindingRules.zeroSureness(of: 0, share: paid) == nil)
        #expect(FindingRules.zeroShare(.impressions) == nil)
    }

    // MARK: - The findings

    @Test func noTrialFromEightHundredDownloadsSaysSo() throws {
        let finding = try #require(zeros(dataset()).first)
        #expect(zeros(dataset()).count == 1)
        #expect(finding.id == "zero.trials")
        #expect(finding.title == "No trials or subscriptions from 800 downloads")
        // 0 of 800: 90% likely under 0.29%.
        #expect(finding.why == "Likely fewer than 1 in 340 start one. Check that onboarding reaches the paywall and its products load.")
        #expect(finding.why.count <= 110)
        #expect(finding.numbers.map(\.value) == ["0 of 800", "28"])
        #expect(finding.surenessDetail == "None of 800 in 28 days: 90% likely fewer than 1 in 340.")
        #expect(finding.sureness == .sure)
        #expect(finding.action == .inAppTexts)
        #expect(finding.size == nil, "No rate of its own to size it with")
        #expect(zeros(dataset(downloads: 149)).first?.sureness == .fairlySure)
        #expect(zeros(dataset(downloads: 148)).isEmpty)
    }

    @Test func oneStartOfAnyKindIsNoZero() {
        for event in [Data.event(.trialStart, 1), Data.event(.paidStart, 1), Data.event(.offerStart, 1)] {
            var dataset = dataset()
            dataset.events = [event]
            #expect(zeros(dataset).isEmpty)
        }
        var without = dataset()
        without.sellsSubscriptions = false
        #expect(zeros(without).isEmpty, "Nothing to start")
        var unread = dataset()
        unread.salesState = .needsVendorNumber
        #expect(zeros(unread).isEmpty)
    }

    @Test func daysWhoseSalesWerentReadAreNoZero() throws {
        var dataset = dataset()
        dataset.salesDays = Set((0..<6).map { Data.through.adding(-$0) })
        #expect(zeros(dataset).isEmpty)
        // A week of them: its own downloads and days.
        dataset.salesDays = Set((0..<10).map { Data.through.adding(-$0) })
        dataset.engagement.append(Data.fact(back: 20, impressions: 4000, views: 200, downloads: 90))
        let finding = try #require(zeros(dataset).first)
        #expect(finding.title.contains("800 downloads"))
        #expect(finding.numbers.last?.value == "10")
    }

    @Test func thePageAndTheTrialHaveTheirOwnZero() throws {
        let page = zeros(dataset(views: 400, downloads: 0))
        #expect(page.map(\.id) == ["zero.downloads"])
        #expect(page.first?.title == "No downloads from 400 page views")
        #expect(page.first?.action == .storePage(locale: nil))
        let results = zeros(dataset(impressions: 1200, views: 0, downloads: 0))
        #expect(results.map(\.id) == ["zero.pageViews"])
        #expect(results.first?.action == .screenshots(locale: nil))

        var ended = dataset()
        ended.events = [Data.event(.trialStart, 60), Data.event(.cancellation, 40, periods: 0, reason: "Canceled")]
        let paid = try #require(zeros(ended).first)
        #expect(paid.id == "zero.paid")
        #expect(paid.title == "None of 40 ended trials became paid")
        #expect(paid.why.count <= 110)
        ended.events.append(Data.event(.paidFromTrial, 1, periods: 1))
        #expect(zeros(ended).isEmpty)
    }

    /// Get in the results isn't a download from the page; not knowing which
    /// were isn't a zero.
    @Test func downloadsStraightFromTheResultsArentThePages() {
        var dataset = dataset(views: 400, downloads: 100)
        dataset.engagement[0].downloadsWithoutPage = 100
        dataset.sellsSubscriptions = false
        #expect(zeros(dataset).map(\.id) == ["zero.downloads"])
        dataset.daysWithoutInputs = [Data.through]
        #expect(zeros(dataset).isEmpty)
    }

    /// It fell to zero: the finding against the days before says more.
    @Test func aStepThatFellToZeroIsSaidOnce() {
        var dataset = dataset()
        dataset.engagement += [Data.fact(back: 30, impressions: 40000, views: 2000, downloads: 800), Data.fact(back: 60, impressions: 1)]
        dataset.events = [Data.event(.trialStart, 80, back: 30)]
        let ids = FindingRules.findings(dataset, context: .empty).map(\.id)
        #expect(ids.contains("step.trials"))
        #expect(!ids.contains("zero.trials"))
    }

    @Test func itWorksBeforeTwentyEightDays() throws {
        var young = AnalyticsDataset(appID: Data.appID, appName: "Lumen Journal")
        young.engagement = (0..<12).map { Data.fact(back: $0, impressions: 1000, views: 100, downloads: 30) }
        let finding = try #require(zeros(young).first)
        #expect(finding.title == "No trials or subscriptions from 270 downloads")
        #expect(finding.numbers.last?.value == "9")
    }
}
