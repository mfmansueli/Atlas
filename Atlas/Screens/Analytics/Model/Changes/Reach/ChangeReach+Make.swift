//
//  ChangeReach+Make.swift
//  Atlas
//

import Foundation

extension ChangeReach {
    /// A change smaller than this isn't a result, however sure the test is:
    /// with thousands a day, ordinary weeks differ by a few percent.
    static let minimumChange = 0.1
    /// The countries without the change need this many on each side.
    static let minimumElsewhere = 100

    /// One group of countries, day by day, before and after.
    private struct Group {
        var before: [Int]
        var after: [Int]

        var shown: (before: Shown, after: Shown) {
            (Shown(count: before.reduce(0, +), days: before.count), Shown(count: after.reduce(0, +), days: after.count))
        }

        var dispersion: Double { AnalyticsStatistics.dispersion(within: [before, after]) }
    }

    /// How often `source` showed the app in `territories` (all, when
    /// empty) on each side, against `elsewhere` where that says more, with
    /// the smallest change 28 days could show. Days Apple's files miss are
    /// left out of both sides.
    static func make(
        _ dataset: AnalyticsDataset, source: String?, territories: Set<String>, elsewhere: Set<String>,
        periods: (before: AnalyticsPeriod, after: AnalyticsPeriod)
    ) -> (reach: ChangeReach, smallest: SmallestChange?) {
        let missing = dataset.missingEngagementDays
        func group(_ territories: Set<String>?) -> Group {
            let filter = FactFilter(territories: territories, source: source)
            var daily: [AnalyticsDay: Int] = [:]
            for fact in dataset.engagement where filter.matches(fact) { daily[fact.day, default: 0] += fact.impressions }
            func counts(_ period: AnalyticsPeriod) -> [Int] { period.days.filter { !missing.contains($0) }.map { daily[$0] ?? 0 } }
            return Group(before: counts(periods.before), after: counts(periods.after))
        }
        let changed = group(territories.isEmpty ? nil : territories)
        let others = territories.isEmpty || elsewhere.isEmpty ? nil : group(elsewhere)
        return make(changed, others: others)
    }

    private static func make(_ changed: Group, others: Group?) -> (reach: ChangeReach, smallest: SmallestChange?) {
        let (before, after) = changed.shown
        let window = Double(ResultsEvaluator.windowDays)
        let expected = before.days > 0 ? Double(before.count) / Double(before.days) * window : 0
        var known: Elsewhere?
        var spread = 0.0
        if let others {
            let shown = others.shown
            if shown.before.count >= minimumElsewhere, shown.after.count >= minimumElsewhere {
                known = Elsewhere(before: shown.before, after: shown.after)
                spread = AnalyticsStatistics.logVariance(shown.after.count, shown.before.count, dispersion: others.dispersion)
            }
        }
        // Fewer people elsewhere than here would blur the answer more than
        // it corrects it: then before and after stand alone.
        let own = AnalyticsStatistics.logVariance(after.count, before.count, dispersion: changed.dispersion)
        let isAgainst = known != nil && own.isFinite && spread <= own
        let reach = ChangeReach(
            before: before, after: after, elsewhere: known, isAgainstElsewhere: isAgainst,
            comparison: comparison(before, after, dispersion: changed.dispersion, against: isAgainst ? known : nil, variance: own + spread)
        )
        let smallest = AnalyticsStatistics.smallestCountChange(
            previous: before.count, expected: expected, dispersion: changed.dispersion, elsewhere: isAgainst ? spread : 0, minimum: minimumChange
        )
        return (reach, smallest)
    }

    /// Per day, now against before; with `elsewhere`, against what happened
    /// there in the same days, so a season or a feature that moved every
    /// country isn't put down to the change.
    private static func comparison(
        _ before: Shown, _ after: Shown, dispersion: Double, against elsewhere: Elsewhere?, variance: Double
    ) -> CountComparison {
        guard before.count + after.count >= AnalyticsStatistics.minimumTotal, before.days > 0, after.days > 0 else {
            return CountComparison(count: after.count, previous: before.count, ratio: nil, outcome: .tooFew, zScore: 0)
        }
        var result = AnalyticsStatistics.compareCounts(
            after.count, exposure: Double(after.days), previous: before.count, previousExposure: Double(before.days), dispersion: dispersion
        )
        if let elsewhere, let ratio = result.ratio, ratio > 0 {
            let net = ratio / (elsewhere.after.perWeek / elsewhere.before.perWeek)
            result.ratio = net
            result.zScore = log(net) / variance.squareRoot()
            result.outcome = AnalyticsStatistics.outcome(score: result.zScore)
        }
        if let change = result.change, abs(change) < minimumChange { result.outcome = .same }
        return result
    }
}
