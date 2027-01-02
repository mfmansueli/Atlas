//
//  AnalyticsDataset+FindingDays.swift
//  Atlas
//

import Foundation

/// The days a finding counts when it has nothing to compare: a country
/// against the others, a step nobody passes.
extension AnalyticsDataset {
    /// The newest days, as every view of Analytics…
    static let findingDays = 28
    /// …or, until there are that many, the complete days so far, from a full
    /// week: fewer say more about the weekday than about the app.
    static let minimumFindingDays = 7

    /// The last 28 days, or every complete day of an app that has fewer;
    /// nil under a week of them.
    var findingPeriod: AnalyticsPeriod? {
        guard dayCount < Self.findingDays else { return period(length: Self.findingDays) }
        guard let first = firstDay, let last = settledThrough, last >= first else { return nil }
        let period = AnalyticsPeriod(first: first, last: last)
        // A day whose file never came isn't a day of data.
        let missing = missingEngagementDays
        return period.days.count { !missing.contains($0) } >= Self.minimumFindingDays ? period : nil
    }

    /// The days a rule about sales alone counts: `findingPeriod` when each
    /// of its 28 days was read, else the newest ones that were. On a Mac that
    /// has just been set up, the store page and the sales start on different
    /// days.
    var salesFindingPeriod: AnalyticsPeriod? {
        guard let salesDays else { return findingPeriod }
        if dayCount >= Self.findingDays, let period = findingPeriod, period.days.allSatisfy(salesDays.contains) { return period }
        return salesDays.max().flatMap { readSales(from: nil, through: $0) }
    }

    /// The days of `findingPeriod` whose sales were read too: what starts
    /// per download divides.
    var startsFindingPeriod: AnalyticsPeriod? {
        guard let period = findingPeriod, salesDays != nil else { return findingPeriod }
        return readSales(from: period.first, through: period.last)
    }

    /// The newest run of days whose sales were read, without a gap, from
    /// `first` on; nil under a week.
    private func readSales(from first: AnalyticsDay?, through last: AnalyticsDay) -> AnalyticsPeriod? {
        guard let salesDays, let newest = salesDays.filter({ $0 <= last }).max() else { return nil }
        var length = 0
        while length < Self.findingDays, salesDays.contains(newest.adding(-length)), first.map({ newest.adding(-length) >= $0 }) ?? true {
            length += 1
        }
        return length >= Self.minimumFindingDays ? AnalyticsPeriod(ending: newest, length: length) : nil
    }
}
