//
//  FunnelChartBalloonTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the balloon over a day of the Overview's daily chart says.
@Suite("Analytics · one day of the funnel's chart")
struct FunnelChartBalloonTests {
    private typealias Data = AnalyticsTestData

    private func chart(_ dataset: AnalyticsDataset = Data.lumen, stage: FunnelStage, changes: [MeasuredChange] = []) throws -> FunnelChart {
        let report = try #require(FunnelReport.make(dataset, days: 28))
        return FunnelChart.make(dataset, report: report, stage: stage, changes: changes)
    }

    private func balloon(_ chart: FunnelChart, back: Int) throws -> ChartBalloonText {
        try chart.balloon(#require(chart.points.first { $0.day == Data.through.adding(-back) }))
    }

    private func push(_ id: String, back: Int, title: String) -> MeasuredChange {
        MeasuredChange(id: id, date: Data.through.adding(-back).date, kind: .screenshots, title: title, localeCodes: [])
    }

    @Test func aRateHasItsPeriodItsAverageAndItsCounts() throws {
        let chart = try chart(stage: .pageViews)
        let balloon = try balloon(chart, back: 0)
        #expect(balloon.title == Data.through.title)
        #expect(balloon.spokenTitle == Data.through.spokenTitle)
        #expect(balloon.value == AnalyticsText.percent(9870.0 / 184_200))
        #expect(balloon.rows.map(\.name) == ["This period", "Average of everything kept"])
        #expect(balloon.rows.first?.value == "\(AnalyticsText.count(9870)) of \(AnalyticsText.count(184_200))")
        #expect(balloon.rows.last?.value == chart.average.map(AnalyticsText.percent))
        #expect(balloon.note == "Apple can still add to this day.")
    }

    @Test func aDayBeforeSaysItsThePreviousPeriod() throws {
        let balloon = try balloon(chart(stage: .pageViews), back: 28)
        #expect(balloon.rows.first?.name == "Previous period")
        #expect(balloon.note == nil, "Nothing more can arrive for it")
    }

    @Test func impressionsAreACountWithItsUnit() throws {
        let balloon = try balloon(chart(stage: .impressions), back: 0)
        #expect(balloon.value == "\(AnalyticsText.count(184_200)) impressions")
        #expect(balloon.rows.isEmpty)
        #expect(balloon.note == "Apple can still add to this day.")
    }

    /// A busy app's empty day is a file that never came, not a day nobody
    /// saw it.
    @Test func aDayAppleNeverSentIsNotAZero() throws {
        let chart = try chart(stage: .impressions)
        let balloon = try balloon(chart, back: 10)
        #expect(chart.points.first { $0.day == Data.through.adding(-10) }?.value == nil)
        #expect(balloon.value == "—")
        #expect(balloon.note == "Apple sent no file for this day.")
    }

    @Test func aFewPeopleShowTheirCountsAndSayItsChance() throws {
        var dataset = Data.lumen
        dataset.engagement = (0..<60).map { Data.fact(back: $0, impressions: 20, views: $0 == 5 ? 0 : 1, downloads: 0) }
        let balloon = try balloon(chart(dataset, stage: .pageViews), back: 5)
        #expect(balloon.value == "0 of 20")
        #expect(balloon.rows.map(\.name) == ["Average of everything kept"], "The number is already the counts")
        #expect(balloon.note == "Too few to tell: rates this small move by chance.")
    }

    @Test func aDayWithNothingBeforeSaysWhatWasMissing() throws {
        var dataset = Data.lumen
        dataset.engagement = (0..<60).map { Data.fact(back: $0, impressions: 200, views: $0 == 5 ? 0 : 10, downloads: $0 == 5 ? 0 : 3) }
        let balloon = try balloon(chart(dataset, stage: .downloads), back: 5)
        #expect(balloon.value == "—")
        #expect(balloon.note == "No page views this day.")
    }

    @Test func aDayReadBeforeTheSplitSaysAtlasCantTell() throws {
        var dataset = Data.lumen
        dataset.daysWithoutInputs = [Data.through.adding(-28)]
        let balloon = try balloon(chart(dataset, stage: .downloads), back: 28)
        #expect(balloon.value == "—")
        #expect(balloon.note == "Atlas can’t tell who opened the page first on this day.")
    }

    @Test func aPushIsNamedOnItsDayOnly() throws {
        let changes = [
            push("a", back: 28, title: "Screenshots · 8 languages"), push("b", back: 28, title: "Subtitle · German"),
            push("c", back: 28, title: "Keywords · Korean"),
        ]
        let chart = try chart(stage: .pageViews, changes: changes)
        #expect(try balloon(chart, back: 28).note == "Pushed from Atlas: Screenshots · 8 languages and 2 more")
        #expect(try balloon(chart, back: 0).note == "Apple can still add to this day.", "One note: what could mislead comes first")
        let one = try self.chart(stage: .pageViews, changes: [changes[1]])
        #expect(try balloon(one, back: 28).note == "Pushed from Atlas: Subtitle · German")
    }
}
