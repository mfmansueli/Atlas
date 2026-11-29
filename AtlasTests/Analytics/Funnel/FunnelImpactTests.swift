//
//  FunnelImpactTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Analytics · the biggest loss and paid per trial")
struct FunnelImpactTests {
    private typealias Data = AnalyticsTestData

    /// A million impressions on both sides. Page views fell from 5% to
    /// 4.6% (z −13: 4,000 views, about 104 trials); trials fell from 10% to
    /// 8.7% of downloads (z −3.8: 180 trials).
    private var dataset: AnalyticsDataset {
        AnalyticsDataset(
            appID: Data.appID,
            appName: "Lumen Journal",
            engagement: [
                Data.fact(impressions: 1_000_000, views: 46000, downloads: 13800),
                Data.fact(back: 28, impressions: 1_000_000, views: 50000, downloads: 15000),
                Data.fact(back: 60, impressions: 1),
            ],
            events: [
                Data.event(.trialStart, 1200), Data.event(.paidFromTrial, 300, periods: 1),
                Data.event(.cancellation, 300, periods: 0, reason: "Canceled"), Data.event(.paidStart, 40, periods: 1),
                Data.event(.trialStart, 1500, back: 28), Data.event(.paidFromTrial, 300, back: 28, periods: 1),
                Data.event(.cancellation, 300, back: 28, periods: 0, reason: "Canceled"),
            ]
        )
    }

    @Test func theBiggestLossIsTheStepThatLostTheMostPeopleNotTheSmallestZ() throws {
        let report = try #require(FunnelReport.make(dataset, days: 28))
        let views = try #require(report.step(.pageViews))
        let trials = try #require(report.step(.trials))
        #expect(views.comparison?.outcome == .lower(.sure))
        #expect(trials.comparison?.outcome == .lower(.sure))
        #expect(try #require(views.comparison?.zScore) < #require(trials.comparison?.zScore))
        let viewsLost = try #require(report.loss(views))
        let trialsLost = try #require(report.loss(trials))
        #expect(trialsLost > viewsLost)
        #expect(report.worstStep?.stage == .trials)
        #expect(report.callout.kind == .loss(.trials))
        // A step that didn't surely fall lost nobody.
        #expect(try report.loss(#require(report.step(.downloads))) == nil)
    }

    @Test func paidPerTrialCountsTrialsThatEndedLikeSubscriptions() throws {
        let report = try #require(FunnelReport.make(dataset, days: 28))
        let paid = try #require(report.step(.paid))
        // Paid starts include the 40 direct purchases…
        #expect(paid.count == 340)
        #expect(report.totals.directPurchases == 40)
        // …paid per trial doesn't: 300 of the 600 trials that ended.
        #expect(paid.rate.measured?.count == 300)
        #expect(paid.rate.measured?.total == 600)
        #expect(report.totals.trialsEnded == 600)
        #expect(report.totals.paidFromTrial == 300)
        // The same number Subscriptions shows.
        let subscriptions = try #require(SubscriptionsReport.make(dataset, period: report.period))
        #expect(subscriptions.trialToPaid.measured?.value == paid.rate.measured?.value)
        #expect(paid.comparison?.outcome == .same)
    }

    @Test func theAssistantReadsTheSameDefinition() {
        let totals = FunnelTotals(trials: 1200, paid: 340, paidFromTrial: 300, trialsEnded: 600, directPurchases: 40)
        #expect(totals.rateCount(.paid) == 300)
        #expect(totals.rateTotal(.paid) == 600)
        #expect(totals.rateTotal(.trials) == nil)
        #expect(totals.fraction(.paid) == 0.5)
        let json = AnalyticsMCPJSON.totals(totals)
        #expect(json["paidFromTrial"] == .int(300))
        #expect(json["trialsEnded"] == .int(600))
        #expect(json["directPurchases"] == .int(40))
    }
}
