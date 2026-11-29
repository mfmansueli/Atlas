//
//  AnalyticsStatistics+Mix.swift
//  Atlas
//

import Foundation

/// A rate compared part by part (indirect standardization): what was
/// counted against what the reference's rate for each part would give.
extension AnalyticsStatistics {
    /// The parts' counts against the reference's rates for each part:
    /// observed minus expected over its variance, the reference's own
    /// uncertainty included. Parts the reference has nothing for are left
    /// out. Too few without `minimumTotal` in the parts, or with fewer than
    /// `minimumCount` both counted and expected.
    static func compareMix(_ strata: [MixStratum], minimumTotal: Int = minimumTotal) -> MixComparison {
        let usable = strata.filter { $0.referenceTotal > 0 && $0.total > 0 }
        let count = usable.reduce(0) { $0 + min($1.count, $1.total) }
        let total = usable.reduce(0) { $0 + $1.total }
        var expected = 0.0
        var variance = 0.0
        for stratum in usable {
            let share = min(1, Double(stratum.referenceCount) / Double(stratum.referenceTotal))
            let size = Double(stratum.total)
            expected += size * share
            variance += size * share * (1 - share) * (1 + size / Double(stratum.referenceTotal))
        }
        guard total >= minimumTotal, max(Double(count), expected) >= Double(minimumCount) else {
            return MixComparison(count: count, total: total, expected: expected, comparison: .tooFew)
        }
        let score = variance > 0 ? (Double(count) - expected) / variance.squareRoot() : 0
        let points = (Double(count) - expected) / Double(total) * 100
        let comparison = PeriodComparison(outcome: outcome(score: score), points: points, zScore: score)
        return MixComparison(count: count, total: total, expected: expected, comparison: comparison)
    }
}
