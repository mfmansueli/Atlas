//
//  RatePart.swift
//  Atlas
//

import Foundation

/// One part of a store page rate over two periods: a source, or a source in
/// one country.
struct RatePart<Key: Hashable & Sendable>: Hashable, Sendable {
    var key: Key
    var count = 0
    var total = 0
    var previousCount = 0
    var previousTotal = 0

    /// People came from it in both periods, so it can be compared with
    /// itself.
    var isShared: Bool { total > 0 && previousTotal > 0 }

    var rate: Double? { total > 0 ? Double(count) / Double(total) : nil }
    var previousRate: Double? { previousTotal > 0 ? Double(previousCount) / Double(previousTotal) : nil }

    /// Its earlier rate, or the one it came with when it's new.
    var ownRate: Double { previousRate ?? rate ?? 0 }

    /// How many more it would have counted at its own earlier rate.
    var lost: Double { Double(total) * (previousRate ?? 0) - Double(count) }

    var stratum: MixStratum {
        MixStratum(count: count, total: total, referenceCount: previousCount, referenceTotal: previousTotal)
    }

    /// The part against itself: exact when few, as the funnel's steps.
    var comparison: PeriodComparison {
        AnalyticsStatistics.compareAllowingFew(count: count, total: total, previousCount: previousCount, previousTotal: previousTotal)
    }

    /// `rate`'s counts in `facts` by `key`, over `period` and `previous`.
    static func parts(
        _ rate: StoreRate, of facts: [EngagementFact], period: AnalyticsPeriod, previous: AnalyticsPeriod, by key: (EngagementFact) -> Key
    ) -> [RatePart] {
        var parts: [Key: RatePart] = [:]
        for fact in facts {
            let isNow = period.contains(fact.day)
            guard isNow || previous.contains(fact.day) else { continue }
            let key = key(fact)
            var part = parts[key] ?? RatePart(key: key)
            if isNow {
                part.count += rate.count(fact)
                part.total += rate.total(fact)
            } else {
                part.previousCount += rate.count(fact)
                part.previousTotal += rate.total(fact)
            }
            parts[key] = part
        }
        return Array(parts.values)
    }
}
