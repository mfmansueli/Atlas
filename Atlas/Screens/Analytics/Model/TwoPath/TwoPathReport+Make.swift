//
//  TwoPathReport+Make.swift
//  Atlas
//

import Foundation

extension TwoPathReport {
    /// The two paths over `period`, each source against itself in
    /// `previous` when there is one. Nil without store-page data.
    static func make(_ dataset: AnalyticsDataset, period: AnalyticsPeriod, previous: AnalyticsPeriod? = nil) -> TwoPathReport? {
        guard dataset.hasEngagement else { return nil }
        let facts = dataset.engagement.filter { period.contains($0.day) }
        let earlier = previous.map { range in dataset.engagement.filter { range.contains($0.day) } } ?? []
        var report = TwoPathReport(appName: dataset.appName, period: period)
        report.arriving = dataset.arriving.flatMap { arriving in
            let first = max(arriving.first, period.first), last = min(arriving.last, period.last)
            return first <= last ? AnalyticsPeriod(first: first, last: last) : nil
        }
        report.isComplete = dataset.hasInputs(in: period)
        report.totals = .storePage(facts, isComplete: report.isComplete)
        let current = rows(facts)
        let before = rows(earlier)
        report.rows = TwoPathSource.allCases.compactMap { source in
            guard var row = current[source], row.impressions + row.pageViews + row.downloads > 0 else { return nil }
            row.cell = TwoPathRateCell.make(
                downloads: row.downloads, impressions: row.impressions, pageViews: row.pageViews,
                pageDownloads: report.isComplete ? row.fromPage : nil
            )
            if previous != nil, let old = before[source] { judge(&row, against: old) }
            return row
        }
        report.impressions = report.rows.reduce(0) { $0 + $1.impressions }
        report.pageViews = report.rows.reduce(0) { $0 + $1.pageViews }
        report.downloads = report.rows.reduce(0) { $0 + $1.downloads }
        report.straight = report.rows.reduce(0) { $0 + $1.straight }
        let without = report.rows.count { !$0.hasImpressions && $0.downloads > 0 }
        report.total = TwoPathSourceRow(
            source: nil, impressions: report.impressions, pageViews: report.pageViews, downloads: report.downloads, straight: report.straight,
            cell: without > 0
                ? .notARate(sourcesWithout: without)
                : TwoPathRateCell.make(
                    downloads: report.downloads, impressions: report.impressions, pageViews: report.pageViews,
                    pageDownloads: report.totals.pageDownloads
                )
        )
        report.days = days(facts, period: period, dataset: dataset)
        return report
    }

    /// Each source's counts. Straight downloads can't exceed downloads.
    private static func rows(_ facts: [EngagementFact]) -> [TwoPathSource: TwoPathSourceRow] {
        var rows: [TwoPathSource: TwoPathSourceRow] = [:]
        for fact in facts {
            let source = TwoPathSource(apple: fact.source)
            var row = rows[source] ?? TwoPathSourceRow(source: source)
            row.impressions += fact.impressions
            row.pageViews += fact.pageViews
            row.downloads += fact.downloads
            row.straight += fact.straightDownloads
            rows[source] = row
        }
        return rows
    }

    /// Better or Worse than the same source's period before, only when the
    /// test is at least fairly sure.
    private static func judge(_ row: inout TwoPathSourceRow, against old: TwoPathSourceRow) {
        guard row.hasImpressions, old.hasImpressions else { return }
        let comparison = AnalyticsStatistics.compare(
            count: row.downloads, total: row.impressions, previousCount: old.downloads, previousTotal: old.impressions
        )
        guard comparison.outcome.isReal else { return }
        row.verdict = comparison.outcome.isHigher ? .better : .worse
        row.verdictSureness = comparison.outcome.howSure
    }

    private static func days(_ facts: [EngagementFact], period: AnalyticsPeriod, dataset: AnalyticsDataset) -> [TwoPathDay] {
        var straight: [AnalyticsDay: Int] = [:]
        var downloads: [AnalyticsDay: Int] = [:]
        for fact in facts {
            downloads[fact.day, default: 0] += fact.downloads
            straight[fact.day, default: 0] += min(fact.downloadsWithoutPage, fact.downloads)
        }
        // From the first day of data, so a new app's chart isn't half empty.
        let first = max(period.first, dataset.firstDay ?? period.first)
        // Once: finding the newest day reads every fact.
        let arriving = dataset.arriving
        return AnalyticsPeriod(first: first, last: period.last).days.map { day in
            let direct = straight[day] ?? 0
            return TwoPathDay(
                day: day, fromPage: max(0, (downloads[day] ?? 0) - direct), straight: direct,
                isArriving: arriving?.contains(day) ?? false, saysWhichWay: !dataset.daysWithoutInputs.contains(day)
            )
        }
    }
}
