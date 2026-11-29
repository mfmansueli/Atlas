//
//  AnalyticsStatistics+Rows.swift
//  Atlas
//

import Foundation

/// The rows of one table against each other: each row is compared with the
/// rest of the table (itself left out, so a big row doesn't pull the
/// average toward itself), and the rows are tested together
/// (Benjamini–Hochberg), so 40 territories don't make four "worse" by
/// chance.
extension AnalyticsStatistics {
    /// Each row's `count` of `total` as a rate, judged against `all` minus
    /// that row. Rows without a measured rate, or whose rest is too small,
    /// keep their rate without a standing. An adjusted probability under
    /// 10% (z 1.645) is better or worse: a false discovery rate of 10%.
    static func rowRates(_ rows: [(count: Int?, total: Int?)], all: (count: Int?, total: Int?)) -> [AnalyticsRate] {
        var rates = rows.map { rate(count: $0.count, total: $0.total) }
        var tests: [Int: (score: Double, reference: Double)] = [:]
        for (index, row) in rows.enumerated() {
            guard rates[index].measured != nil, let count = row.count, let total = row.total,
                  let allCount = all.count, let allTotal = all.total
            else { continue }
            let rest = (count: allCount - count, total: allTotal - total)
            guard rest.total >= minimumTotal, rest.count >= 0, rest.count <= rest.total else { continue }
            let comparison = compareAllowingFew(
                count: count, total: total, previousCount: rest.count, previousTotal: rest.total, minimumTotal: minimumTotal
            )
            guard comparison.outcome != .tooFew else { continue }
            tests[index] = (comparison.zScore, Double(rest.count) / Double(rest.total))
        }
        let adjusted = benjaminiHochberg(tests.mapValues { twoSidedP($0.score) })
        for (index, test) in tests {
            guard var measured = rates[index].measured else { continue }
            measured.judge(score: test.score, reference: test.reference, probability: adjusted[index])
            rates[index] = .measured(measured)
        }
        return rates
    }

    /// Benjamini–Hochberg: each probability adjusted for the others tested
    /// with it (the smallest m·p/rank from its rank up), capped at 1.
    static func benjaminiHochberg<Key: Hashable>(_ probabilities: [Key: Double]) -> [Key: Double] {
        let sorted = probabilities.sorted { $0.value < $1.value }
        let tested = Double(sorted.count)
        var adjusted: [Key: Double] = [:]
        var running = 1.0
        for (offset, entry) in sorted.enumerated().reversed() {
            running = min(running, entry.value * tested / Double(offset + 1))
            adjusted[entry.key] = min(1, running)
        }
        return adjusted
    }
}
