//
//  AnalyticsStatistics+Exact.swift
//  Atlas
//

import Foundation

/// Exact tests for small counts (Fisher, binomial, Clopper–Pearson) and the
/// normal distribution that turns their probabilities into the same z the
/// large-count tests give, so every verdict uses one scale.
extension AnalyticsStatistics {
    /// The one-sided 90% upper bound of `count` of `total` (Clopper–Pearson):
    /// with 0 of 24, 90% likely under 9.1%. 1 without a total.
    static func upperBound(count: Int, total: Int, level: Double = 0.9) -> Double {
        guard total > 0, count < total else { return 1 }
        let tail = 1 - level
        let size = Double(total)
        if count <= 0 { return 1 - pow(tail, 1 / size) }
        // P(X ≤ count) falls as p grows: find where it reaches the tail.
        var low = Double(count) / size
        var high = 1.0
        for _ in 0..<60 {
            let middle = (low + high) / 2
            if binomialCDF(count, of: total, share: middle) > tail { low = middle } else { high = middle }
        }
        return high
    }

    /// Fisher's exact test of `count` of `total` against `previousCount` of
    /// `previousTotal`: the two-sided probability (the smaller tail, doubled).
    static func fisherTwoSided(count: Int, total: Int, previousCount: Int, previousTotal: Int) -> Double {
        let all = total + previousTotal
        let successes = count + previousCount
        guard all > 0, successes > 0, successes < all else { return 1 }
        let lowest = max(0, total - (all - successes))
        let highest = min(successes, total)
        let base = logChoose(all, total)
        var below = 0.0
        var above = 0.0
        for value in lowest...highest {
            let probability = exp(logChoose(successes, value) + logChoose(all - successes, total - value) - base)
            if value <= count { below += probability }
            if value >= count { above += probability }
        }
        return min(1, 2 * min(below, above))
    }

    /// `count` of `trials` against an expected `share` (binomial): the
    /// two-sided probability (the smaller tail, doubled).
    static func binomialTwoSided(_ count: Int, of trials: Int, share: Double) -> Double {
        guard trials > 0, share > 0, share < 1 else { return 1 }
        let below = binomialCDF(count, of: trials, share: share)
        let above = count > 0 ? 1 - binomialCDF(count - 1, of: trials, share: share) : 1
        return min(1, 2 * min(below, above))
    }

    /// P(X ≤ `count`) for X binomial with `trials` and `share`.
    static func binomialCDF(_ count: Int, of trials: Int, share: Double) -> Double {
        guard count >= 0 else { return 0 }
        guard count < trials, share > 0 else { return 1 }
        guard share < 1 else { return 0 }
        let (logShare, logRest) = (log(share), log(1 - share))
        var sum = 0.0
        for value in 0...count {
            sum += exp(logChoose(trials, value) + Double(value) * logShare + Double(trials - value) * logRest)
        }
        return min(1, sum)
    }

    // MARK: - The normal scale

    /// The two-sided probability of a z this far from 0.
    static func twoSidedP(_ score: Double) -> Double {
        erfc(abs(score) / 2.0.squareRoot())
    }

    /// The z whose two-sided probability is `probability`, with the sign of
    /// `sign` (the difference's direction). Capped at ±8.
    static func zScore(twoSidedP probability: Double, sign: Double) -> Double {
        guard probability < 1, sign != 0 else { return 0 }
        let magnitude = min(8, normalQuantile(1 - max(probability, 1e-300) / 2))
        return sign > 0 ? magnitude : -magnitude
    }

    /// The standard normal's quantile (Acklam's approximation, relative
    /// error under 1.2e-9).
    static func normalQuantile(_ probability: Double) -> Double {
        let value = min(max(probability, 1e-300), 1 - 1e-16)
        let tail = 0.02425
        if value < tail { return lowerTail(value) }
        if value > 1 - tail { return -lowerTail(1 - value) }
        let upper = [-39.69683028665376, 220.9460984245205, -275.9285104469687, 138.3577518672690, -30.66479806614716, 2.506628277459239]
        let lower = [-54.47609879822406, 161.5858368580409, -155.6989798598866, 66.80131188771972, -13.28068155288572]
        let centered = value - 0.5
        let square = centered * centered
        let top = (((((upper[0] * square + upper[1]) * square + upper[2]) * square + upper[3]) * square + upper[4]) * square + upper[5]) * centered
        let bottom = ((((lower[0] * square + lower[1]) * square + lower[2]) * square + lower[3]) * square + lower[4]) * square + 1
        return top / bottom
    }

    private static func lowerTail(_ value: Double) -> Double {
        let upper = [-0.007784894002430293, -0.3223964580411365, -2.400758277161838, -2.549732539343734, 4.374664141464968, 2.938163982698783]
        let lower = [0.007784695709041462, 0.3224671290700398, 2.445134137142996, 3.754408661907416]
        let root = (-2 * log(value)).squareRoot()
        let top = ((((upper[0] * root + upper[1]) * root + upper[2]) * root + upper[3]) * root + upper[4]) * root + upper[5]
        let bottom = (((lower[0] * root + lower[1]) * root + lower[2]) * root + lower[3]) * root + 1
        return top / bottom
    }

    /// log(n choose k).
    static func logChoose(_ total: Int, _ chosen: Int) -> Double {
        guard chosen >= 0, chosen <= total else { return -.infinity }
        return lgamma(Double(total) + 1) - lgamma(Double(chosen) + 1) - lgamma(Double(total - chosen) + 1)
    }
}
