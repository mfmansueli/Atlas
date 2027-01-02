//
//  ReportFindingSizesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The newer reports' findings count the days there are and say about how
/// much a month they concern.
@Suite("Analytics · how large the newer reports' findings are")
struct ReportFindingSizesTests {
    typealias Rows = ReportsTestData

    private func findings(_ facts: [AppleReportKind: [ReportFact]], subscribers: [SubscriberFact] = []) -> [AnalyticsFinding] {
        var dataset = AnalyticsDataset(appID: AnalyticsTestData.appID, appName: "Lumen")
        dataset.reports = Rows.archive(facts)
        dataset.subscribers = subscribers
        dataset.gracePeriod = GracePeriodSetting(id: "grace", isOn: false)
        return FindingRules.reportFindings(dataset, now: .now)
    }

    // MARK: - Billing

    /// `lost` subscribers over `days` days of reports.
    private func billing(lost: Int, days: Int, subscribers: [SubscriberFact] = []) -> AnalyticsFinding? {
        findings([.subscriptionEvents: [
            Rows.event(0, grouping: "Involuntary Churn", subType: "Involuntary Churn from Paid", reason: "Billing Issue", count: lost - 1),
            Rows.event(days - 1, grouping: "Involuntary Churn", subType: "Involuntary Churn from Paid", reason: "Billing Issue", count: 1),
        ]], subscribers: subscribers).first { $0.id == "billing.gracePeriod" }
    }

    @Test func aWeekOfReportsIsEnoughAndNamed() throws {
        #expect(billing(lost: 20, days: 6) == nil)
        let week = try #require(billing(lost: 20, days: 7))
        #expect(week.title == "20 lost to failed charges in 7 days")
        #expect(try #require(billing(lost: 20, days: 12)).title == "20 lost to failed charges in 12 days")
        // Never more than 28.
        #expect(try #require(billing(lost: 20, days: 40)).title == "19 lost to failed charges in 28 days")
    }

    @Test func aFewLostInAWeekArentAMonthsWorth() {
        // 4 in a week would be 17 a month, from four people.
        #expect(billing(lost: 4, days: 7) == nil)
        #expect(billing(lost: 5, days: 7) != nil)
        // Ten a month: 9 in 28 days are 9.6 and read as 10, 8 as 9.
        #expect(billing(lost: 8, days: 28) == nil)
        #expect(billing(lost: 9, days: 28) != nil)
    }

    @Test func lostChargesAreSizedAtTheirSubscriptionsOwnProceeds() throws {
        func charged(_ charges: Int) -> [SubscriberFact] {
            [
                SubscriberFact(
                    day: Rows.last, appID: AnalyticsTestData.appID, subscription: "Pro Monthly", territory: "US", charges: charges,
                    proceeds: Decimal(charges * 5)
                ),
                // Another subscription's price isn't theirs.
                SubscriberFact(
                    day: Rows.last, appID: AnalyticsTestData.appID, subscription: "Pro Yearly", territory: "US", charges: 300, proceeds: 12000
                ),
            ]
        }
        let sized = try #require(billing(lost: 14, days: 28, subscribers: charged(30))?.size)
        #expect(sized.unit == .dollars)
        #expect(abs(sized.amount - 75) < 0.001)
        // Under 30 charges there's no average: the people are the size.
        let people = try #require(billing(lost: 14, days: 28, subscribers: charged(29))?.size)
        #expect(people.unit == .subscribers)
        #expect(abs(people.amount - 15) < 0.001)
        #expect(billing(lost: 14, days: 28)?.size?.unit == .subscribers)
    }

    // MARK: - Offers and the cancel screen

    /// 4 of 60 paid, against 80 of 200 of the other offer: 20 fewer.
    @Test func aWeakOfferIsSizedAgainstTheOthers() throws {
        let weak = try #require(findings([.subscriptionEvents: [
            Rows.event(
                27, grouping: "Offer Starts", subType: "Free Trial Starts", offerType: "Free Trial", offer: "1 week free", duration: "1 Week", count: 200
            ),
            Rows.event(
                3, grouping: "Paid Subscriptions from Offers", subType: "Full Price from Free Trial", offerType: "Free Trial", offer: "1 week free", count: 80
            ),
            Rows.event(5, grouping: "Offer Starts", subType: "Offer Code Starts", offerType: "Offer Code", offer: "PODCAST30", duration: "1 Month", count: 60),
            Rows.event(
                0, grouping: "Paid Subscriptions from Offers", subType: "Full Price from Paid Offer", offerType: "Offer Code", offer: "PODCAST30", count: 4
            ),
        ]]).first { $0.id == "offer.PODCAST30" })
        let size = try #require(weak.size)
        #expect(size.unit == .paidPlans)
        #expect(abs(size.amount - 20 * 30.0 / 28) < 0.001)
    }

    /// 100 of 200 stayed with an offer, 20 of 200 with text alone: 80 more.
    @Test func messagesAreSizedOverTheirCompleteDays() throws {
        let message = try #require(findings([.retention: [
            Rows.retention(10, event: "Page views", type: "Offer message", id: "rm-1", count: 200),
            Rows.retention(10, event: "Cancels", type: "Offer message", id: "rm-1", count: 100),
            Rows.retention(10, event: "Page views", id: "rm-2", count: 200),
            Rows.retention(10, event: "Cancels", id: "rm-2", count: 180),
            // The newest day, still arriving: the ones above are complete.
            Rows.retention(0, event: "Page views", id: "rm-2", count: 1),
        ]]).first { $0.id == "retention.offerMessage" })
        #expect(message.surenessDetail.hasSuffix("last 7 complete days"))
        let size = try #require(message.size)
        #expect(size.unit == .subscribers)
        #expect(abs(size.amount - 80 * 30.0 / 7) < 0.001)
    }
}
