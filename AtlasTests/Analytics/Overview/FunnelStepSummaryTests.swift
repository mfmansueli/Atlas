//
//  FunnelStepSummaryTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

@Suite("Analytics · the Overview's funnel cards")
struct FunnelStepSummaryTests {
    private func measured(_ count: Int, of total: Int) -> AnalyticsRate {
        let value = Double(count) / Double(total)
        return .measured(MeasuredRate(count: count, total: total, value: value, low: value * 0.9, high: value * 1.1, bars: 3))
    }

    @Test func aStepSaysItsShareInWordsWithTheVerdictAndPoints() {
        var step = FunnelStep(stage: .pageViews, count: 9870, rate: measured(9870, of: 182_800))
        step.comparison = PeriodComparison(outcome: .lower(.sure), points: -0.4, zScore: -4)
        let summary = FunnelStepSummary.make(step, isNew: false)
        let percent = AnalyticsText.percent(9870.0 / 182_800.0)
        #expect(summary.sentence == "\(percent) of impressions opened the page")
        #expect(summary.verdict == .worse)
        #expect(summary.points == AnalyticsText.points(-0.4))
        #expect(summary.howSure == .sure)
        #expect(summary.tooltip.contains("How sure: Sure"))
        #expect(summary.accessibilityText.contains("Product page views"))
        #expect(summary.accessibilityText.contains("Worse"))
    }

    @Test func eachStepHasItsOwnSentence() {
        #expect(FunnelStepSummary.sentence(.downloads, share: "x") == "x of page views downloaded")
        #expect(FunnelStepSummary.sentence(.trials, share: "x") == "x of downloads started a trial")
        #expect(FunnelStepSummary.sentence(.paid, share: "x") == "x of ended trials paid")
        #expect(FunnelStepSummary.sentence(.downloads, share: "x", base: .impressions) == "x of impressions became downloads")
        #expect(FunnelStepSummary.sentence(.impressions, share: "x") == nil)
    }

    @Test func aDifferenceThatCouldBeChanceIsAboutTheSameAndNotVerySure() {
        var step = FunnelStep(stage: .downloads, count: 400, rate: measured(400, of: 9000))
        step.comparison = PeriodComparison(outcome: .same, points: 0.1, zScore: 0.3)
        let summary = FunnelStepSummary.make(step, isNew: false)
        #expect(summary.verdict == .same)
        #expect(summary.verdict?.title == "About the same")
        #expect(summary.howSure == .notVerySure)
        var better = step
        better.comparison = PeriodComparison(outcome: .higher(.fairlySure), points: 0.6, zScore: 2)
        #expect(FunnelStepSummary.make(better, isNew: false).verdict == .better)
        #expect(FunnelStepSummary.make(better, isNew: false).howSure == .fairlySure)
    }

    @Test func tooFewShowsCountsInsteadOfARate() {
        let step = FunnelStep(stage: .trials, count: 3, rate: .tooFew(count: 3, total: 40))
        let summary = FunnelStepSummary.make(step, isNew: false)
        #expect(summary.sentence == "3 of 40 downloads started a trial")
        #expect(summary.plainWord == "Too few to tell")
        #expect(summary.verdict == nil)
        #expect(summary.howSure == nil)
    }

    @Test func aMissingStepSaysWhy() {
        let step = FunnelStep(stage: .paid, count: nil, gap: .needsVendorNumber, rate: .missing)
        let summary = FunnelStepSummary.make(step, isNew: false)
        #expect(summary.count == "—")
        #expect(summary.isGap)
        #expect(summary.sentence == FunnelGap.needsVendorNumber.text)
    }

    @Test func theFirstStepComparesItsCountAndANewAppHasNoVerdict() {
        var first = FunnelStep(stage: .impressions, count: 182_800, rate: .missing)
        first.change = "+7%"
        first.countComparison = AnalyticsStatistics.compareCounts(182_800, previous: 171_900)
        let real = FunnelStepSummary.make(first, isNew: false)
        #expect(real.sentence == "+7% vs before")
        #expect(real.verdict == .better)
        #expect(real.howSure == .sure)
        let step = FunnelStep(stage: .pageViews, count: 500, rate: measured(500, of: 9000))
        let new = FunnelStepSummary.make(step, isNew: true)
        #expect(new.verdict == nil)
        #expect(new.plainWord == "No earlier period yet")
    }

    @Test func aCountChangeThatCouldBeChanceShowsBothCounts() {
        var first = FunnelStep(stage: .impressions, count: 3, rate: .missing)
        first.countComparison = AnalyticsStatistics.compareCounts(3, previous: 1)
        let summary = FunnelStepSummary.make(first, isNew: false)
        #expect(summary.sentence == "3 against 1 before")
        #expect(summary.verdict == nil)
        #expect(summary.plainWord == "Too few to tell")
        // Enough to say it: 1,020 against 1,000.
        first.countComparison = AnalyticsStatistics.compareCounts(1020, previous: 1000)
        #expect(FunnelStepSummary.make(first, isNew: false).verdict == .same)
    }

    @Test func underThreeSaysAnUpperBoundNotVerySure() {
        let step = FunnelStep(stage: .trials, count: 0, rate: AnalyticsStatistics.rate(count: 0, total: 24))
        let summary = FunnelStepSummary.make(step, isNew: false)
        #expect(summary.sentence == "0 of 24 downloads started a trial")
        #expect(summary.plainWord == "Fewer than 1 in 10")
        #expect(summary.howSure == .notVerySure)
    }

    @Test func moreInAStepThanTheOneBeforeSaysSoWithoutAPercent() {
        let step = FunnelStep(stage: .downloads, count: 312, rate: AnalyticsStatistics.rate(count: 312, total: 280))
        let summary = FunnelStepSummary.make(step, isNew: false)
        #expect(summary.sentence == "312 downloads from the page, more than the 280 page views")
        #expect(summary.verdict == nil)
        // The card's own number is out of impressions: not page views.
        #expect(FunnelStepSummary.more(.downloads, count: 312, total: 280, base: .impressions) == "312 downloads, more than the 280 impressions")
    }

    @Test func theDownloadsCardSaysDownloadsPerImpression() throws {
        let report = try #require(FunnelReport.make(AnalyticsTestData.lumen, days: 28))
        let downloads = try #require(FunnelStepSummary.make(report).first { $0.stage == .downloads })
        #expect(downloads.sentence == "\(AnalyticsText.percent(3120.0 / 184_200)) of impressions became downloads")
        // 1.69% against 1.85% of impressions, one source: lower for sure.
        #expect(downloads.verdict == .worse)
        #expect(downloads.howSure == .sure)
    }
}
