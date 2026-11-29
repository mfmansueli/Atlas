//
//  ResultSeries.swift
//  Atlas
//

import Foundation

/// A result's chart (board 98): the step day by day where the change
/// showed (After Changes' `ChangeChart`), and, dashed, the same step where
/// it didn't, when that can be counted.
struct ResultSeries: Hashable, Sendable {
    var chart: ChangeChart
    /// The places without the change; empty when unknown.
    var comparison: [FunnelChartPoint]

    var maximum: Double {
        max(chart.maximum, (comparison.compactMap(\.value).max() ?? 0) * 1.15)
    }

    var minimum: Double {
        min(chart.minimum, (comparison.compactMap(\.value).min() ?? chart.minimum) * 0.8)
    }

    static func make(_ result: ChangeResult, dataset: AnalyticsDataset, context: AnalyticsContext) -> ResultSeries? {
        guard let chart = ChangeChart.make(result, dataset: dataset, context: context) else { return nil }
        return ResultSeries(chart: chart, comparison: comparison(result, dataset: dataset, context: context))
    }

    /// Daily rate where the change's languages aren't shown; only the
    /// steps App Analytics counts (sales have no language).
    private static func comparison(_ result: ChangeResult, dataset: AnalyticsDataset, context: AnalyticsContext) -> [FunnelChartPoint] {
        guard let stage = result.change.stage, stage == .pageViews || stage == .downloads else { return [] }
        let changed = context.territories(showing: result.change.localeCodes)
        let others = Set(dataset.engagement.map(\.territory)).subtracting(changed)
        guard !changed.isEmpty, !others.isEmpty else { return [] }
        let filter = FactFilter(territories: others, source: result.change.kind.source)
        let days = result.before.days + result.after.days
        let shown = Set(days)
        var counts: [AnalyticsDay: (step: Int, previous: Int)] = [:]
        for fact in dataset.engagement where shown.contains(fact.day) && filter.matches(fact) {
            var value = counts[fact.day] ?? (0, 0)
            switch stage {
            case .pageViews:
                value.step += fact.pageViews
                value.previous += fact.impressions
            default:
                value.step += fact.downloads
                value.previous += fact.pageViews
            }
            counts[fact.day] = value
        }
        let points = days.map { day in
            FunnelChartPoint(day: day, value: counts[day].flatMap { $0.previous > 0 ? Double($0.step) / Double($0.previous) : nil })
        }
        return points.allSatisfy { $0.value == nil } ? [] : points
    }
}
