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
    /// them: search only for search text, the languages it changed.
    private static func make(
        _ change: MeasuredChange, dataset: AnalyticsDataset, context: AnalyticsContext,
        periods: (before: AnalyticsPeriod, after: AnalyticsPeriod), state: State, beforeDays: Int
    ) -> ChangeResult? {
        guard let stage = change.stage else { return nil }
        var filter = FactFilter(source: change.kind.source)
        let territories = context.territories(showing: change.localeCodes)
        if !territories.isEmpty { filter.territories = territories }
        let totalsBefore = dataset.totals(in: periods.before, filter: filter)
        let totalsAfter = dataset.totals(in: periods.after, filter: filter)
        // Sales aren't split by source: the other steps use the territories only.
        var open = filter
        open.source = nil
        let openBefore = dataset.totals(in: periods.before, filter: open)
        let openAfter = dataset.totals(in: periods.after, filter: open)
        func side(_ stage: FunnelStage, title: String, _ lhs: FunnelTotals, _ rhs: FunnelTotals) -> Side? {
            guard stage.previous != nil, FunnelReport.gap(for: stage, in: dataset) == nil else { return nil }
            return Side(
                title: title, before: lhs.rate(stage), after: rhs.rate(stage),
                comparison: AnalyticsStatistics.compare(
                    count: rhs.rateCount(stage), total: rhs.rateTotal(stage), previousCount: lhs.rateCount(stage), previousTotal: lhs.rateTotal(stage)
                )
            )
        }
        guard let main = side(stage, title: change.stageTitle, totalsBefore, totalsAfter) else { return nil }
        let others = change.kind.otherStages.compactMap { side($0, title: $0.rateTitle, openBefore, openAfter) }
        return ChangeResult(
            change: change, state: state, before: periods.before, after: periods.after, main: main, others: others, beforeDays: beforeDays
        )
    }
}
