//
//  ChangeResult+Make.swift
//  Atlas
//

import Foundation

extension ChangeResult {
    /// Measures `change` in `dataset`; nil for price changes (Pricing →
    /// Results has them) and without data. The before side covers only the
    /// days Apple's data reaches; the after side stops before the newest
    /// three days, which are still arriving.
    static func make(_ change: MeasuredChange, dataset: AnalyticsDataset, context: AnalyticsContext) -> ChangeResult? {
        // A change waiting for its version isn't on the App Store yet.
        guard change.isLive, change.stage != nil, let settled = dataset.settledThrough, let first = dataset.firstDay else { return nil }
        let window = ResultsEvaluator.windowDays
        let fullBefore = AnalyticsPeriod(ending: change.day.adding(-1), length: window)
        let hasBefore = fullBefore.last >= first
        // Data that starts inside the window: only the days it covers.
        let before = hasBefore ? AnalyticsPeriod(first: max(fullBefore.first, first), last: fullBefore.last) : fullBefore
        let fullAfter = AnalyticsPeriod(first: change.day, last: change.day.adding(window - 1))
        let after = AnalyticsPeriod(first: change.day, last: min(fullAfter.last, max(settled, change.day)))
        let state: State = if !hasBefore {
            .noBefore
        } else if settled < fullAfter.last {
            .measuring(day: max(after.length, 1), ends: fullAfter.last.adding(AnalyticsDataset.arrivingDays).date)
        } else {
            .final
        }
        let beforeDays = hasBefore ? before.length : 0
        return make(change, dataset: dataset, context: context, periods: (before, after), state: state, beforeDays: beforeDays)
    }

    /// The sides over `periods`, counted the way the change should move
    /// them: search only for search text and screenshots, the languages it
    /// changed.
    private static func make(
        _ change: MeasuredChange, dataset: AnalyticsDataset, context: AnalyticsContext,
        periods: (before: AnalyticsPeriod, after: AnalyticsPeriod), state: State, beforeDays: Int
    ) -> ChangeResult? {
        guard let stage = change.stage else { return nil }
        let territories = context.territories(changedBy: change.localeCodes)
        // Sales aren't split by source: the steps after use the territories only.
        let open = FactFilter(territories: territories.isEmpty ? nil : territories)
        var filter = open
        filter.source = change.kind.source
        let main = stage == .impressions
            ? reach(of: change, dataset: dataset, context: context, periods: periods)
            : side(stage, title: change.stageTitle, dataset: dataset, periods: periods, filter: filter)
        guard let main else { return nil }
        let others = change.kind.otherStages.compactMap { other in
            other == .pageViews && change.kind == .searchText
                ? side(
                    other, title: String(localized: "Tap-through from search", comment: "kind:label · After Changes, a new search text’s second number"),
                    dataset: dataset, periods: periods, filter: filter
                )
                : side(other, title: other.rateTitle, dataset: dataset, periods: periods, filter: open)
        }
        return ChangeResult(
            change: change, state: state, before: periods.before, after: periods.after, main: main, others: others, beforeDays: beforeDays
        )
    }

    /// One step's rate on both sides, with the smallest change it could show.
    private static func side(
        _ stage: FunnelStage, title: String, dataset: AnalyticsDataset,
        periods: (before: AnalyticsPeriod, after: AnalyticsPeriod), filter: FactFilter
    ) -> Side? {
        guard stage.previous != nil, FunnelReport.gap(for: stage, in: dataset) == nil else { return nil }
        let before = dataset.totals(in: periods.before, filter: filter)
        let after = dataset.totals(in: periods.after, filter: filter)
        // A day that says which downloads opened the page is never compared
        // with one that doesn't.
        if stage == .downloads, before.lacksPageDownloads || after.lacksPageDownloads {
            return Side(title: title, before: before.rate(stage), after: after.rate(stage), comparison: .tooFew, isUnknown: true)
        }
        var side = Side(
            title: title, before: before.rate(stage), after: after.rate(stage),
            comparison: AnalyticsStatistics.compare(
                count: after.rateCount(stage), total: after.rateTotal(stage),
                previousCount: before.rateCount(stage), previousTotal: before.rateTotal(stage)
            )
        )
        guard let total = before.rateTotal(stage), let share = side.before.fraction else { return side }
        let daily = Double(total) / Double(max(periods.before.length, 1))
        side.perWeek = daily * 7
        side.smallest = AnalyticsStatistics.smallestChange(
            share: share, previousTotal: total, total: Int((daily * Double(ResultsEvaluator.windowDays)).rounded())
        )
        return side
    }

    /// How often the change's source showed the app where its languages
    /// show, against the countries that can't show them.
    private static func reach(
        of change: MeasuredChange, dataset: AnalyticsDataset, context: AnalyticsContext, periods: (before: AnalyticsPeriod, after: AnalyticsPeriod)
    ) -> Side? {
        guard dataset.hasEngagement else { return nil }
        let (reach, smallest) = ChangeReach.make(
            dataset, source: change.kind.source, territories: context.territories(changedBy: change.localeCodes),
            elsewhere: context.territories(without: change.localeCodes), periods: periods
        )
        return Side(
            title: change.stageTitle,
            comparison: PeriodComparison(outcome: reach.comparison.outcome, points: nil, zScore: reach.comparison.zScore),
            reach: reach, smallest: smallest, perWeek: reach.before.perWeek
        )
    }
}
