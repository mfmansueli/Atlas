//
//  ChangeChartBalloonTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the balloon over a day of After Changes' chart says.
@Suite("Analytics · one day around a push")
struct ChangeChartBalloonTests {
    private let day = AnalyticsTestData.through

    private func chart(_ stage: FunnelStage) -> ChangeChart {
        ChangeChart(stage: stage, points: [], changeDay: day, afterStart: 28)
    }

    @Test func aRateHasItsNameAndItsCounts() {
        let point = FunnelChartPoint(day: day.adding(1), value: 0.05, count: 50, total: 1000)
        let balloon = chart(.pageViews).balloon(point)
        #expect(balloon.title == day.adding(1).title)
        #expect(balloon.value == AnalyticsText.percent(0.05))
        #expect(balloon.rows.map(\.name) == ["Daily rate"])
        #expect(balloon.rows.map(\.value) == ["50 of \(AnalyticsText.count(1000))"])
        #expect(balloon.note == nil)
    }

    @Test func thePushsOwnDaySaysSo() {
        let balloon = chart(.impressions).balloon(FunnelChartPoint(day: day, value: 85))
        #expect(balloon.value == "85 impressions")
        #expect(balloon.rows.isEmpty)
        #expect(balloon.note == ChangeChart.pushName)
    }

    @Test func aDayWithoutAFileSaysSo() {
        let point = FunnelChartPoint.make(day.adding(-3), stage: .impressions, totals: nil, isMissing: true, isArriving: false)
        let balloon = chart(.impressions).balloon(point)
        #expect(balloon.value == "—")
        #expect(balloon.note == "Apple sent no file for this day.")
    }

    /// Paid per trial is only sales: a store page file that never came
    /// takes nothing from it, and nothing more arrives.
    @Test func salesDontWaitForTheStorePage() {
        var totals = FunnelTotals()
        totals.paidFromTrial = 4
        totals.trialsEnded = 40
        let point = FunnelChartPoint.make(day, stage: .paid, totals: totals, isMissing: true, isArriving: true)
        #expect(point.value == 0.1)
        #expect(!point.isArriving)
        #expect(point.countsText == "4 of 40")
        #expect(point.note(.paid) == nil)
    }
}
