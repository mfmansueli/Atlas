//
//  OverviewNumberFacts+Analytics.swift
//  Atlas
//

import Foundation

extension OverviewNumberFacts {
    /// From Apple's reports; nil before the first numbers arrive.
    init?(dataset: AnalyticsDataset, results: [ResultEntry]) {
        guard let report = FunnelReport.make(dataset, days: 28) else { return nil }
        let twoPath = TwoPathReport.make(dataset, period: report.period, previous: report.previous)
        let source = twoPath?.row(.search)
        first = (report.isNew ? max(report.period.first, dataset.firstDay ?? report.period.first) : report.period.first).date
        last = report.period.last.date
        isNew = report.isNew
        downloads = report.totals.downloads
        searchDownloads = source?.downloads
        trials = report.totals.trials
        sellsSubscriptions = dataset.sellsSubscriptions
        canReadSales = dataset.salesState != .needsVendorNumber && dataset.salesState != .keyCannotRead
        search = Self.changed(results) ?? Self.period(source, before: report.previous.flatMap { previous in
            TwoPathReport.make(dataset, period: previous)?.row(.search)
        })
    }

    /// The newest change that really moved how many open the page.
    private static func changed(_ results: [ResultEntry]) -> Search? {
        let moved = results.filter { entry in
            guard entry.change.stage == .pageViews, let result = entry.result else { return false }
            return result.main.comparison.outcome.isReal && entry.reading?.hasFirstReading == true
        }
        guard let entry = moved.max(by: { $0.change.date < $1.change.date }), let main = entry.result?.main,
              let rate = main.after.fraction, let before = main.before.fraction else { return nil }
        return Search(rate: rate, before: before, change: ResultWords.changeName(entry.change.kind))
    }

    private static func period(_ row: TwoPathSourceRow?, before: TwoPathSourceRow?) -> Search? {
        guard let row, row.hasImpressions else { return nil }
        var search = Search(rate: Double(row.pageViews) / Double(row.impressions))
        if let before, before.hasImpressions {
            let comparison = AnalyticsStatistics.compare(
                count: row.pageViews, total: row.impressions, previousCount: before.pageViews, previousTotal: before.impressions
            )
            if comparison.outcome.isReal { search.before = Double(before.pageViews) / Double(before.impressions) }
        }
        return search
    }
}
