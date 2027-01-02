//
//  ChangeChart.swift
//  Atlas
//

import Foundation

/// After Changes' chart (board 92): the step a push should move, day by
/// day, over the 28 days before it and the days after, counted the way its
/// result is (search only for search text, the languages it changed).
struct ChangeChart: Hashable, Sendable {
    var stage: FunnelStage
    var points: [FunnelChartPoint]
    var changeDay: AnalyticsDay
    /// Where the days after the push start in `points`.
    var afterStart: Int

    /// Times shown, not a rate: what a new search text should move.
    var isCount: Bool { stage == .impressions }

    var title: String {
        isCount
            ? String(localized: "Times shown in search, daily", comment: "kind:title · After Changes chart")
            : String(localized: "\(stage.rateTitle), daily", comment: "kind:title · After Changes chart")
    }

    var isEmpty: Bool { points.allSatisfy { $0.value == nil } }

    var maximum: Double {
        let top = points.compactMap(\.value).max() ?? 0
        return top == 0 ? (isCount ? 1 : 0.01) : top * 1.15
    }

    /// A value on the axis: "1.9%" or "85".
    func text(_ value: Double) -> String {
        isCount ? AnalyticsText.count(Int(value.rounded())) : AnalyticsText.percent(value)
    }

    var minimum: Double {
        (points.compactMap(\.value).min() ?? 0) * 0.8
    }

    /// The chart in a sentence, for VoiceOver.
    var accessibilityText: String {
        let values = points.compactMap(\.value)
        guard let low = values.min(), let high = values.max() else { return title }
        return String(
            localized: "\(title), from \(text(low)) to \(text(high)); pushed on \(AnalyticsText.day(changeDay.date)).",
            comment: "kind:accessibility-label · After Changes chart"
        )
    }

    /// The chart of `result`'s step in `dataset`; nil for price changes
    /// and without data.
    static func make(_ result: ChangeResult, dataset: AnalyticsDataset, context: AnalyticsContext) -> ChangeChart? {
        guard let stage = result.change.stage else { return nil }
        var filter = FactFilter(source: result.change.kind.source)
        let territories = context.territories(changedBy: result.change.localeCodes)
        if !territories.isEmpty { filter.territories = territories }
        let days = result.before.days + result.after.days
        let byDay = dataset.dailyTotals(on: Set(days), filter: filter)
        // Once: both read every fact.
        let missing = dataset.missingEngagementDays
        let arriving = dataset.arriving
        let points = days.map { day in
            FunnelChartPoint.make(
                day, stage: stage, totals: byDay[day], isMissing: missing.contains(day), isArriving: arriving?.contains(day) ?? false
            )
        }
        let chart = ChangeChart(stage: stage, points: points, changeDay: result.change.day, afterStart: result.before.length)
        return chart.isEmpty ? nil : chart
    }
}
