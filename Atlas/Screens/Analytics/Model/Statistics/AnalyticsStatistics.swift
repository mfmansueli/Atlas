//
//  AnalyticsStatistics.swift
//  Atlas
//

import Foundation

/// The one place rates, ranges and verdicts are computed, so Funnel, Break
/// It Down, Subscriptions and After Changes always agree. How sure is
/// always about the claim (better, worse, fell), from the test's z; the
/// range's width is only the rate's precision.
enum AnalyticsStatistics {
    /// z for a 90% two-sided range.
    static let z90 = 1.645
    /// z beyond which a difference is "sure" (99%).
    static let z99 = 2.58
    /// A rate needs this many in the step before…
    static let minimumTotal = 30
    /// …and this many in the step itself.
    static let minimumCount = 3
    /// A change between two periods needs this many in the step before…
    static let minimumComparedTotal = 100
    /// …and this many in the step itself, on both sides.
    static let minimumComparedCount = 5

    /// The Wilson score interval of `count` out of `total` at 90%. A count
    /// over its total (more downloads than page views) would make the
    /// variance negative: the range uses the share clamped to 0…1, and
    /// `value` keeps the raw ratio, so `isOverTotal` can say so.
    static func wilson(count: Int, total: Int) -> WilsonInterval {
        guard total > 0 else { return .zero }
        let size = Double(total)
        let raw = Double(count) / size
        let share = min(max(raw, 0), 1)
        let score = z90
        let denominator = 1 + score * score / size
        let center = (share + score * score / (2 * size)) / denominator
        let half = score * (share * (1 - share) / size + score * score / (4 * size * size)).squareRoot() / denominator
        return WilsonInterval(low: max(0, center - half), high: min(1, center + half), value: raw, halfWidth: half)
    }

    /// `count` of `total` as a rate, against a fixed `average` when there
    /// is one (one-sample z). Rows of a table are compared with the rest of
    /// the table instead: `rowRates`.
    static func rate(count: Int?, total: Int?, average: Double? = nil) -> AnalyticsRate {
        guard let count, let total else { return .missing }
        // Nothing to divide by: page views from a website have no
        // impressions, and "12 of 0" says nothing.
        if total == 0, count > 0 { return .missing }
        if total > 0, count > total { return .moreThanTotal(count: count, total: total) }
        guard total >= minimumTotal, count >= minimumCount else { return .tooFew(count: count, total: total) }
        var measured = measuredRate(count: count, total: total)
        if let average {
            measured.judge(score: zScore(count: count, total: total, against: average), reference: average)
        }
        return .measured(measured)
    }

    /// The rate with its range, and its precision as 1…3 bars: three when
    /// the range is within ±12% of the rate, two within ±30%.
    static func measuredRate(count: Int, total: Int) -> MeasuredRate {
        let interval = wilson(count: count, total: total)
        let relative = interval.halfWidth / max(interval.value, 1e-6)
        let bars = relative < 0.12 ? 3 : relative < 0.3 ? 2 : 1
        return MeasuredRate(count: count, total: total, value: interval.value, low: interval.low, high: interval.high, bars: bars)
    }

    /// z of `count` of `total` against a fixed `average`.
    static func zScore(count: Int, total: Int, against average: Double) -> Double {
        guard total > 0 else { return 0 }
        let size = Double(total)
        let share = Double(count) / size
        var variance = average * (1 - average) / size
        if variance <= 0 { variance = share * (1 - share) / size }
        guard variance > 0 else { return 0 }
        return (share - average) / variance.squareRoot()
    }

    /// A period's rate against an earlier period's (pooled two-proportion
    /// z-test): "sure" beyond 99%, "fairly sure" beyond 90%.
    /// Two groups seen at the same time (a message against No Message, a
    /// version against the one before) use `minimumTotal` 30 and
    /// `minimumCount` 3, as a single rate does.
    static func compare(
        count: Int?, total: Int?, previousCount: Int?, previousTotal: Int?,
        minimumTotal: Int = minimumComparedTotal, minimumCount: Int = minimumComparedCount
    ) -> PeriodComparison {
        twoRates(
            count: count, total: total, previousCount: previousCount, previousTotal: previousTotal,
            minimums: (minimumTotal, minimumCount), exactWhenFew: false
        )
    }

    /// The same test, but a side with fewer than `minimumComparedCount`
    /// (none before, two now) is tested exactly (Fisher) instead of being
    /// too few: a zero baseline can still be a real difference.
    static func compareAllowingFew(
        count: Int?, total: Int?, previousCount: Int?, previousTotal: Int?, minimumTotal: Int = minimumComparedTotal
    ) -> PeriodComparison {
        twoRates(
            count: count, total: total, previousCount: previousCount, previousTotal: previousTotal,
            minimums: (minimumTotal, minimumComparedCount), exactWhenFew: true
        )
    }

    private static func twoRates(
        count: Int?, total: Int?, previousCount: Int?, previousTotal: Int?, minimums: (total: Int, count: Int), exactWhenFew: Bool
    ) -> PeriodComparison {
        guard let count, let total, let previousCount, let previousTotal,
              total >= minimums.total, previousTotal >= minimums.total, count >= 0, previousCount >= 0
        else { return .tooFew }
        // A count over its total isn't a share: compared as all of it.
        let (now, before) = (min(count, total), min(previousCount, previousTotal))
        let points = (Double(now) / Double(total) - Double(before) / Double(previousTotal)) * 100
        let score: Double
        if now >= minimums.count, before >= minimums.count {
            score = pooledZ(count: now, total: total, previousCount: before, previousTotal: previousTotal)
        } else if exactWhenFew {
            let probability = fisherTwoSided(count: now, total: total, previousCount: before, previousTotal: previousTotal)
            score = zScore(twoSidedP: probability, sign: points)
        } else {
            return .tooFew
        }
        return PeriodComparison(outcome: outcome(score: score), points: points, zScore: score)
    }

    /// The pooled two-proportion z of `count` of `total` against
    /// `previousCount` of `previousTotal`.
    static func pooledZ(count: Int, total: Int, previousCount: Int, previousTotal: Int) -> Double {
        let now = Double(count) / Double(total)
        let before = Double(previousCount) / Double(previousTotal)
        let pooled = Double(count + previousCount) / Double(total + previousTotal)
        let variance = pooled * (1 - pooled) * (1 / Double(total) + 1 / Double(previousTotal))
        return variance > 0 ? (now - before) / variance.squareRoot() : 0
    }

    // MARK: - How sure

    /// Beyond 99% sure, beyond 90% fairly sure; nil when it could be chance.
    static func confidence(score: Double) -> ComparisonConfidence? {
        abs(score) > z99 ? .sure : abs(score) > z90 ? .fairlySure : nil
    }

    /// Higher or lower when the test's z is beyond 90%, the same otherwise.
    static func outcome(score: Double) -> ComparisonOutcome {
        guard let confidence = confidence(score: score) else { return .same }
        return score > 0 ? .higher(confidence) : .lower(confidence)
    }

    /// How sure a claim is from its test's z: a difference that could be
    /// chance is Not very sure (README-DS §9).
    static func howSure(score: Double) -> HowSure {
        confidence(score: score)?.howSure ?? .notVerySure
    }
}
