//
//  ImpressionFall.swift
//  Atlas
//

import Foundation

/// How often the app was shown in the newest week against a week of the
/// days before it, tested against how much those days vary.
struct ImpressionFall: Hashable, Sendable {
    var comparison: CountComparison
    /// Impressions a week before.
    var weeklyBefore: Double

    /// `days` holds each day's impressions by its number; a day that isn't
    /// there had none. `baseline` leaves out the days whose file never came.
    init(_ days: [Int: Int], recent: AnalyticsPeriod, baseline: [AnalyticsDay]) {
        let before = baseline.map { days[$0.number] ?? 0 }
        let total = before.reduce(0, +)
        weeklyBefore = Double(total) * Double(recent.length) / Double(max(baseline.count, 1))
        comparison = AnalyticsStatistics.compareCounts(
            recent.days.reduce(0) { $0 + (days[$1.number] ?? 0) }, exposure: Double(recent.length),
            previous: total, previousExposure: Double(max(baseline.count, 1)), dispersion: AnalyticsStatistics.dispersion(of: before)
        )
    }

    /// Impressions a week fewer than before.
    var lost: Double { weeklyBefore - Double(comparison.count) }

    /// It surely fell, by enough to say.
    var isWorthSaying: Bool {
        comparison.outcome.isLower && (comparison.change ?? 0) <= -FindingRules.impressionFall
    }
}
