//
//  AnalyticsDataset+Totals.swift
//  Atlas
//

import Foundation

extension AnalyticsDataset {
    /// The funnel's counts in `period` for the facts `filter` lets through.
    func totals(in period: AnalyticsPeriod, filter: FactFilter = .all) -> FunnelTotals {
        var totals = FunnelTotals()
        if engagementState == .ready {
            totals = .storePage(
                engagement.lazy.filter { period.contains($0.day) && filter.matches($0) }, isComplete: hasInputs(in: period)
            )
        }
        guard hasSales, filter.allowsSales else { return totals }
        totals.countSales(events.lazy.filter { period.contains($0.day) && filter.matches(territory: $0.territory, device: $0.device) })
        let charges = subscribers.filter { period.contains($0.day) && filter.matches(territory: $0.territory, device: $0.device) }
        totals.proceeds = charges.reduce(Decimal(0)) { $0 + $1.proceeds }
        totals.charges = charges.reduce(0) { $0 + $1.charges }
        return totals
    }

    /// Each of `days`' counts for the facts `filter` lets through, counted
    /// as `totals(in:filter:)` counts a period: what the charts draw. A day
    /// without any facts isn't there.
    func dailyTotals(on days: Set<AnalyticsDay>, filter: FactFilter = .all) -> [AnalyticsDay: FunnelTotals] {
        var byDay: [AnalyticsDay: FunnelTotals] = [:]
        if engagementState == .ready {
            let facts = engagement.filter { days.contains($0.day) && filter.matches($0) }
            for (day, facts) in Dictionary(grouping: facts, by: \.day) {
                byDay[day] = .storePage(facts, isComplete: !daysWithoutInputs.contains(day))
            }
        }
        guard hasSales, filter.allowsSales else { return byDay }
        let sales = events.filter { days.contains($0.day) && filter.matches(territory: $0.territory, device: $0.device) }
        let salesByDay = Dictionary(grouping: sales, by: \.day)
        for day in Set(byDay.keys).union(salesByDay.keys) {
            byDay[day, default: FunnelTotals()].countSales(salesByDay[day] ?? [])
        }
        return byDay
    }

    /// Whether every day of `period` says which downloads opened the page
    /// first: false when some were read before Atlas kept that.
    func hasInputs(in period: AnalyticsPeriod) -> Bool {
        !daysWithoutInputs.contains { period.contains($0) }
    }

    /// The last `length` days of data, or nil without any.
    func period(length: Int) -> AnalyticsPeriod? {
        through.map { AnalyticsPeriod(ending: $0, length: length) }
    }

    /// Everything kept, for the app's long-run average.
    var wholePeriod: AnalyticsPeriod? {
        guard let first = firstDay, let last = through else { return nil }
        return AnalyticsPeriod(first: first, last: last)
    }
}
