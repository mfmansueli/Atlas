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
    /// Each rate counts what the funnel's step counts
    /// (`FunnelTotals.rateCount`), so a row, the total and the cards agree.
    static func judgedRows(_ rows: [BreakdownRow], all: FunnelTotals) -> [BreakdownRow] {
        func rates(_ stage: FunnelStage) -> [AnalyticsRate] {
            AnalyticsStatistics.rowRates(
                rows.map { (count: $0.totals.rateCount(stage), total: $0.totals.rateTotal(stage)) },
                all: (count: all.rateCount(stage), total: all.rateTotal(stage))
            )
        }
        let views = rates(.pageViews)
        let downloads = rates(.downloads)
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
