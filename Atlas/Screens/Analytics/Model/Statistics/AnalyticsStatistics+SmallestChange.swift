//
//  AnalyticsStatistics+SmallestChange.swift
//  Atlas
//

import Foundation

/// How large a change has to be before a comparison shows it.
extension AnalyticsStatistics {
    /// z for finding a real change 8 times out of 10.
    static let zPower80 = 0.8416
    /// Changes tried, 5% apart; past the last one, no change people make
    /// would show.
    private static let triedRatios = stride(from: 1.05, through: 10, by: 0.05)

    /// For a rate: `share` of `previousTotal` before, and `total` expected
    /// after. Nil when even ten times more wouldn't show, or either side is
    /// under the least a comparison needs.
    static func smallestChange(share: Double, previousTotal: Int, total: Int) -> SmallestChange? {
        guard share > 0, share < 1, previousTotal >= minimumComparedTotal, total >= minimumComparedTotal,
              share * Double(previousTotal) >= Double(minimumComparedCount)
        else { return nil }
        let (before, after) = (Double(previousTotal), Double(total))
        for ratio in triedRatios {
            let changed = share * ratio
            guard changed < 1 else { return nil }
            let pooled = (share * before + changed * after) / (before + after)
            let chance = (pooled * (1 - pooled) * (1 / before + 1 / after)).squareRoot()
            let spread = (share * (1 - share) / before + changed * (1 - changed) / after).squareRoot()
            if changed - share >= z90 * chance + zPower80 * spread { return SmallestChange(ratio: ratio) }
        }
        return nil
    }

    /// For a count: `previous` before and `expected` after with no change,
    /// each varying `dispersion` times more than chance. `elsewhere` is
    /// the variance the places without the change add (`logVariance`).
    static func smallestCountChange(
        previous: Int, expected: Double, dispersion: Double = 1, elsewhere: Double = 0, minimum: Double = 0
    ) -> SmallestChange? {
        guard previous >= minimumComparedCount, expected > 0 else { return nil }
        for ratio in triedRatios where ratio - 1 >= minimum - 1e-9 {
            let variance = max(dispersion, 1) * (1 / Double(previous) + 1 / (expected * ratio)) + elsewhere
            if log(ratio) >= (z90 + zPower80) * variance.squareRoot() { return SmallestChange(ratio: ratio) }
        }
        return nil
    }

    /// The variance of the logarithm of `count` ÷ `previous`.
    static func logVariance(_ count: Int, _ previous: Int, dispersion: Double = 1) -> Double {
        guard count > 0, previous > 0 else { return .infinity }
        return max(dispersion, 1) * (1 / Double(count) + 1 / Double(previous))
    }

    /// How much more daily counts vary than chance would, inside each
    /// period: a change between the periods isn't part of it.
    static func dispersion(within periods: [[Int]]) -> Double {
        var sum = 0.0
        var degrees = 0
        for period in periods where period.count >= 2 {
            let mean = Double(period.reduce(0, +)) / Double(period.count)
            guard mean > 0 else { continue }
            sum += period.reduce(0) { $0 + (Double($1) - mean) * (Double($1) - mean) / mean }
            degrees += period.count - 1
        }
        return degrees > 0 ? max(1, sum / Double(degrees)) : 1
    }
}
