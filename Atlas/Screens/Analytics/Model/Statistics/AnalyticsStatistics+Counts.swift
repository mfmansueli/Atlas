//
//  AnalyticsStatistics+Counts.swift
//  Atlas
//

import Foundation

/// Counts against counts: Poisson rate tests for a count that isn't a share
/// of anything (impressions, charges, subscribers, deletions per
/// device-day).
extension AnalyticsStatistics {
    /// Up to this many in both counts together, the test is exact
    /// (binomial); beyond it, normal.
    static let exactCountLimit = 2000

    /// `count` over `exposure` (days, device-days) against `previous` over
    /// `previousExposure`. Given both together, `count` is binomial with the
    /// share of the exposure under no change. `dispersion` (≥ 1) widens the
    /// test for counts that vary more than chance (days differ, the same
    /// devices repeat): the variance is multiplied by it.
    static func compareCounts(
        _ count: Int, exposure: Double = 1, previous: Int, previousExposure: Double = 1, dispersion: Double = 1
    ) -> CountComparison {
        guard count >= 0, previous >= 0, exposure > 0, previousExposure > 0 else {
            return CountComparison(count: count, previous: previous, ratio: nil, outcome: .tooFew, zScore: 0)
        }
        let ratio = previous > 0 ? (Double(count) / exposure) / (Double(previous) / previousExposure) : nil
        let both = count + previous
        guard both > 0 else { return CountComparison(count: count, previous: previous, ratio: ratio, outcome: .same, zScore: 0) }
        let share = exposure / (exposure + previousExposure)
        let expected = Double(both) * share
        let score: Double
        if dispersion <= 1, both <= exactCountLimit {
            let probability = binomialTwoSided(count, of: both, share: share)
            score = zScore(twoSidedP: probability, sign: Double(count) - expected)
        } else {
            let variance = Double(both) * share * (1 - share) * max(dispersion, 1)
            score = variance > 0 ? (Double(count) - expected) / variance.squareRoot() : 0
        }
        return CountComparison(count: count, previous: previous, ratio: ratio, outcome: outcome(score: score), zScore: score)
    }

    /// How much more daily counts vary than chance would (variance ÷ mean,
    /// at least 1): impressions move with the weekday and featuring, so a
    /// plain Poisson test would call every wobble real.
    static func dispersion(of dailyCounts: [Int]) -> Double {
        guard dailyCounts.count >= 2 else { return 1 }
        let values = dailyCounts.map(Double.init)
        let mean = values.reduce(0, +) / Double(values.count)
        guard mean > 0 else { return 1 }
        let variance = values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count - 1)
        return max(1, variance / mean)
    }
}
