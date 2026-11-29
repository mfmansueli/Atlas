//
//  BreakdownTable+Standings.swift
//  Atlas
//

import Foundation

/// Better or worse than average, per column: each row against the rest of
/// the app (the row left out), all rows of the column tested together
/// (Benjamini–Hochberg), so a table of 40 territories doesn't mark some
/// worse by chance.
extension BreakdownTable {
    static func judgedRows(_ rows: [BreakdownRow], all: FunnelTotals) -> [BreakdownRow] {
        let views = AnalyticsStatistics.rowRates(
            rows.map { (count: $0.totals.pageViews, total: $0.totals.impressions) }, all: (count: all.pageViews, total: all.impressions)
        )
        let downloads = AnalyticsStatistics.rowRates(
            rows.map { (count: $0.totals.downloads, total: $0.totals.pageViews) }, all: (count: all.downloads, total: all.pageViews)
        )
        let starts = AnalyticsStatistics.rowRates(
            rows.map { (count: $0.totals.starts, total: $0.totals.downloads) }, all: (count: all.starts, total: all.downloads)
        )
        return rows.indices.map { index in
            var row = rows[index]
            row.viewRate = views[index]
            row.downloadRate = downloads[index]
            row.startRate = starts[index]
            return row
        }
    }

    /// Each row's trial → paid from Apple's subscription reports, against
    /// the rest of the app's the same way.
    static func judgedTrialToPaid(_ counts: [SubscriberCounts?], all: SubscriberCounts) -> [AnalyticsRate] {
        AnalyticsStatistics.rowRates(
            counts.map { (count: $0?.trialConverted, total: $0?.trialsEnded) },
            all: (count: all.trialConverted, total: all.trialsEnded)
        )
    }
}
