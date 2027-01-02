//
//  FallOrigin.swift
//  Atlas
//

import Foundation

/// Where most of a fall is: one source in one country, when the rest held.
/// A fall that's the same everywhere has no origin.
struct FallOrigin: Hashable, Sendable {
    /// It has to explain at least this much of the fall.
    static let explained = 0.5

    var place: SourceInCountry
    /// Its rate, or its impressions a week.
    var before: Double
    var now: Double

    /// The origin of a rate that fell, from its parts by source and
    /// country: the one that lost the most at its own earlier rate, when
    /// its fall is real (every part tested together) and the others',
    /// without it, isn't.
    static func ofRate(_ parts: [RatePart<SourceInCountry>]) -> FallOrigin? {
        let shared = parts.filter(\.isShared)
        let lost = shared.reduce(0) { $0 + $1.lost }
        guard lost > 0, let top = shared.max(by: { ($0.lost, $1.key) < ($1.lost, $0.key) }), !top.key.territory.isEmpty,
              top.lost >= explained * lost, let before = top.previousRate, let now = top.rate
        else { return nil }
        let tested = Dictionary(uniqueKeysWithValues: shared.map { ($0.key, $0.comparison) }).filter { $0.value.outcome != .tooFew }
        let adjusted = AnalyticsStatistics.benjaminiHochberg(tested.mapValues { AnalyticsStatistics.twoSidedP($0.zScore) })
        guard let own = tested[top.key], own.zScore < 0, let probability = adjusted[top.key],
              AnalyticsStatistics.confidence(score: AnalyticsStatistics.zScore(twoSidedP: probability, sign: -1)) != nil
        else { return nil }
        let rest = AnalyticsStatistics.compareMix(
            shared.filter { $0.key != top.key }.map(\.stratum), minimumTotal: AnalyticsStatistics.minimumComparedTotal
        ).comparison.outcome
        guard rest != .tooFew, !rest.isLower else { return nil }
        return FallOrigin(place: top.key, before: before, now: now)
    }

    /// The country most of `source`'s missing impressions are from: its own
    /// fall is real, and the other countries, with enough impressions to
    /// tell, didn't fall enough to be worth saying.
    static func ofImpressions(
        from source: String, in facts: [EngagementFact], recent: AnalyticsPeriod, baseline: [AnalyticsDay]
    ) -> FallOrigin? {
        var daily: [String: [Int: Int]] = [:]
        for fact in facts where fact.source == source && fact.day <= recent.last {
            daily[fact.territory, default: [:]][fact.day.number, default: 0] += fact.impressions
        }
        let falls = daily.mapValues { ImpressionFall($0, recent: recent, baseline: baseline) }
        let lost = falls.values.reduce(0) { $0 + $1.lost }
        guard lost > 0, let (territory, top) = falls.max(by: { ($0.value.lost, $1.key) < ($1.value.lost, $0.key) }), !territory.isEmpty,
              top.lost >= explained * lost, top.comparison.outcome.isLower
        else { return nil }
        var others: [Int: Int] = [:]
        for (code, days) in daily where code != territory {
            others.merge(days, uniquingKeysWith: +)
        }
        let rest = ImpressionFall(others, recent: recent, baseline: baseline)
        guard rest.weeklyBefore >= Double(FindingRules.impressionMinimumWeekly), !rest.isWorthSaying else { return nil }
        return FallOrigin(
            place: SourceInCountry(source: source, territory: territory), before: top.weeklyBefore, now: Double(top.comparison.count)
        )
    }
}
