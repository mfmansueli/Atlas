//
//  BreakdownMonthTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Break It Down by referrer, campaign and page: Apple's month when the
/// daily files leave out most of the people.
@Suite("Analytics · Break It Down by month")
struct BreakdownMonthTests {
    /// Nov 10, 2026.
    private let through = AnalyticsTestData.through
    private let october = AnalyticsDay(number: 20767 - 40)

    private func named(_ day: AnalyticsDay, _ referrer: String, views: Int) -> EngagementFact {
        var fact = EngagementFact(day: day, territory: "", source: "Web Referrer", device: "", page: "Default product page", referrer: referrer)
        fact.pageViews = views
        return fact
    }

    /// `daily` views from reddit.com on one October day, `monthly` in Apple's month.
    private func dataset(daily: Int, monthly: Int) -> AnalyticsDataset {
        var dataset = AnalyticsTestData.lumen
        dataset.pages = daily > 0 ? [named(october.adding(4), "reddit.com", views: daily)] : []
        dataset.periods.apply(
            PeriodDownload(batches: [.engagement(
                "m", kind: .engagement, granularity: .monthly, processing: through, facts: [named(october, "reddit.com", views: monthly)]
            )]),
            looking: [.monthly], now: through.date
        )
        return dataset
    }

    private func table(_ dataset: AnalyticsDataset, _ dimension: BreakdownDimension = .referrer) -> BreakdownTable {
        BreakdownTable.make(dataset, dimension: dimension, period: AnalyticsPeriod(ending: through, length: 28), context: .empty)
    }

    @Test func aSiteThatSendsOneADayIsOnlyInTheMonth() {
        #expect(october.iso == "2026-10-01")
        let table = table(dataset(daily: 0, monthly: 31))
        #expect(table.rows.map(\.name) == ["reddit.com"])
        #expect(table.rows.first?.totals.pageViews == 31)
        #expect(table.period == ReportGranularity.monthly.period(from: october))
        #expect(table.insteadText == "Showing October: too few people came each day for Apple’s daily files.")
        #expect(table.footer.hasPrefix("October from Apple’s own file."))
    }

    /// Neither site has impressions: the one that sends more comes first.
    @Test func sitesWithoutImpressionsAreSortedByPageViews() {
        var dataset = dataset(daily: 0, monthly: 31)
        dataset.periods.apply(
            PeriodDownload(batches: [.engagement(
                "n", kind: .engagement, granularity: .monthly, processing: through.adding(1),
                facts: [named(october, "example.com", views: 12), named(october, "reddit.com", views: 31)]
            )]),
            looking: [.monthly], now: through.date
        )
        let table = table(dataset)
        #expect(table.sorted(by: .impressions, ascending: false).map(\.name) == ["reddit.com", "example.com"])
        #expect(table.rows.allSatisfy { $0.viewRate == .missing })
    }

    @Test func daysThatHaveMostOfThePeopleStay() {
        let table = table(dataset(daily: 25, monthly: 31))
        #expect(table.instead == nil)
        #expect(table.period.length == 28)
        #expect(table.insteadText == nil)
    }

    @Test func onlyWhatTheDailyFilesLeaveOutIsShownByMonth() {
        let dataset = dataset(daily: 0, monthly: 31)
        #expect(table(dataset, .territory).instead == nil)
        #expect(table(dataset, .source).instead == nil)
        // The default page alone is in every daily file.
        #expect(table(dataset, .productPage).instead == nil)
    }

    @Test func anOldMonthIsntShownAsNow() {
        var dataset = dataset(daily: 0, monthly: 31)
        dataset.engagement.append(AnalyticsTestData.fact(back: -70, impressions: 10))
        #expect(table(dataset).instead == nil)
    }

    @Test func theMonthIsNeverPartOfTheTotals() {
        #expect(dataset(daily: 0, monthly: 31).totals(in: AnalyticsPeriod(ending: through, length: 90)).pageViews == 9870 + 10420)
    }
}
