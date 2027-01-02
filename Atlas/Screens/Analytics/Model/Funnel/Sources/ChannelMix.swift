//
//  ChannelMix.swift
//  Atlas
//

import Foundation

/// A rate that fell because people came from other sources, while no source
/// got worse: more of them from one where fewer go on, or fewer from one
/// where more do. Nothing on the page explains it.
struct ChannelMix: Hashable, Sendable {
    /// The shift has to explain at least this much of the fall.
    static let explained = 0.5

    var rate: StoreRate
    /// The source whose change in people explains most of the fall…
    var source: String
    /// …whether it brings more of them than before, or fewer…
    var isMore: Bool
    /// …and its part of everyone, 0…1, in each period.
    var shareBefore: Double
    var shareNow: Double
    /// The rate over every source.
    var before: Double
    var now: Double
    /// How sure the whole rate fell.
    var howSure: HowSure

    /// nil unless the whole rate surely fell, the sources at their own
    /// earlier rates didn't, and the shift between them explains most of it.
    static func make(_ rate: StoreRate, parts: [RatePart<String>]) -> ChannelMix? {
        let now = (count: parts.reduce(0) { $0 + $1.count }, total: parts.reduce(0) { $0 + $1.total })
        let before = (count: parts.reduce(0) { $0 + $1.previousCount }, total: parts.reduce(0) { $0 + $1.previousTotal })
        let whole = AnalyticsStatistics.compare(
            count: now.count, total: now.total, previousCount: before.count, previousTotal: before.total
        )
        guard case let .lower(confidence) = whole.outcome, noneGotWorse(parts) else { return nil }
        let rates = (before: Double(before.count) / Double(before.total), now: Double(now.count) / Double(now.total))
        // The rate today's people would give with each source at its earlier
        // rate (a new one at the rate it came with): the shift alone.
        let expected = parts.reduce(0) { $0 + Double($1.total) * $1.ownRate }
        guard expected / Double(now.total) - rates.before <= explained * (rates.now - rates.before) else { return nil }
        // The source whose people, put back to how many they were, undo the
        // most of it.
        let effects = parts.map { part in
            let people = now.total - part.total + part.previousTotal
            let back = expected + Double(part.previousTotal - part.total) * part.ownRate
            return (part: part, effect: people > 0 ? expected / Double(now.total) - back / Double(people) : 0)
        }
        guard let top = effects.min(by: { ($0.effect, $0.part.key) < ($1.effect, $1.part.key) }), top.effect < 0, !top.part.key.isEmpty
        else { return nil }
        return ChannelMix(
            rate: rate, source: top.part.key, isMore: top.part.total > top.part.previousTotal,
            shareBefore: Double(top.part.previousTotal) / Double(before.total), shareNow: Double(top.part.total) / Double(now.total),
            before: rates.before, now: rates.now, howSure: confidence.howSure
        )
    }

    /// The sources there were in both periods have enough people to tell,
    /// and neither together nor one by one do they do surely worse.
    private static func noneGotWorse(_ parts: [RatePart<String>]) -> Bool {
        let shared = parts.filter(\.isShared)
        let together = AnalyticsStatistics.compareMix(shared.map(\.stratum), minimumTotal: AnalyticsStatistics.minimumComparedTotal)
        guard together.comparison.outcome != .tooFew, !together.comparison.outcome.isLower else { return false }
        return !shared.contains { $0.comparison.outcome.isLower }
    }

    var title: String {
        String(localized: "The mix of sources changed, not the page", comment: "kind:title · the Analytics funnel, a rate fell and no source got worse")
    }

    /// "Page views per impression: 6.0% → 5.0%. More came from Browse, where
    /// it’s lower. No source got worse."
    var text: String {
        let name = FindingRules.impressionSourceName(source)
        let rates = "\(AnalyticsText.percent(before)) → \(AnalyticsText.percent(now))"
        return isMore
            ? String(
                localized: "\(rate.title): \(rates). More came from \(name), where it’s lower. No source got worse.",
                comment: "kind:description · the Analytics funnel, a rate fell because of where people came from"
            )
            : String(
                localized: "\(rate.title): \(rates). Fewer came from \(name), where it’s higher. No source got worse.",
                comment: "kind:description · the Analytics funnel, a rate fell because of where people came from"
            )
    }
}
