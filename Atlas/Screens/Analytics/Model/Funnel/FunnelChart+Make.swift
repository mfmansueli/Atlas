//
//  FunnelChart+Make.swift
//  Atlas
//

import Foundation

extension FunnelChart {
    /// The chart of `stage` under `report`.
    static func make(_ dataset: AnalyticsDataset, report: FunnelReport, stage: FunnelStage, changes: [MeasuredChange]) -> FunnelChart {
        let gap = FunnelReport.gap(for: stage, in: dataset) ?? stage.previous.flatMap { FunnelReport.gap(for: $0, in: dataset) }
        let days = (report.previous?.days ?? []) + report.period.days
        var chart = FunnelChart(stage: stage, points: [], currentStart: report.previous?.length ?? 0, average: nil, marks: [], gap: gap)
        guard gap == nil else { return chart }
        let shown = Set(days)
        let byDay = dataset.dailyTotals(on: shown)
        // Once: both read every fact.
        let missing = dataset.missingEngagementDays
        let arriving = dataset.arriving
        chart.points = days.map { day in
            FunnelChartPoint.make(
                day, stage: stage, totals: byDay[day], isMissing: missing.contains(day), isArriving: arriving?.contains(day) ?? false
            )
        }
        if stage == .downloads, byDay.values.contains(where: \.lacksPageDownloads) { chart.note = EngagementInputs.incompleteText }
        if stage != .impressions, !report.isNew, let whole = dataset.wholePeriod, whole.length > report.days * 2 {
            chart.average = dataset.totals(in: whole).fraction(stage)
        }
        chart.marks = changes.filter { shown.contains($0.day) }
        return chart
    }
}
