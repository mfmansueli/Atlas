//
//  OfferResultsEvaluator.swift
//  Atlas
//

import Foundation

/// Reads each change before and after it went live (board 101): the 28
/// days before against the days after, up to 28, through Apple's settled
/// days. A row's verdict: Waiting while queued, Waiting to go live before
/// its day, Too few under 10 events (a bound, Not very sure), Too early
/// before day 28, then Better, Worse or Same with how sure.
enum OfferResultsEvaluator {
    static func report(changes: [OfferResultChange], reader: OfferCountsReader, today: Date) -> OfferResultsReport {
        let rows = changes.map { rows(for: $0, reader: reader, today: today) }
        // Worse first (§10: by impact), the rest as they came.
        let ordered = rows.filter { $0.contains { $0.verdict == .worse } } + rows.filter { !$0.contains { $0.verdict == .worse } }
        return OfferResultsReport(trials: trials(changes: changes, reader: reader, today: today), changes: changes, rows: ordered.flatMap(\.self))
    }

    /// The changes listed without readings, when sales can't be read.
    static func unread(changes: [OfferResultChange]) -> OfferResultsReport {
        let rows = changes.map { change in
            OfferResultRow(
                changeID: change.id, metric: change.kind.metrics[0], title: change.title,
                live: change.live.map(OfferResultsText.live) ?? notPushed, liveNote: change.isQueued ? inReviewAndPush : nil
            )
        }
        return OfferResultsReport(trials: nil, changes: changes, rows: rows)
    }

    // MARK: - Rows

    static func rows(for change: OfferResultChange, reader: OfferCountsReader, today: Date) -> [OfferResultRow] {
        guard let windows = change.windows, let live = change.live else { return queuedRows(change, reader: reader) }
        let afterPeriod = windows.after(settled: reader.settledThrough)
        let before = reader.counts(in: windows.before, product: change.product, territories: change.territoryCodes)
        let after = afterPeriod.map { reader.counts(in: $0, product: change.product, territories: change.territoryCodes) }
        let metrics = metrics(for: change, before: before, after: after)
        let day = windows.day(on: today)
        return metrics.enumerated().map { index, metric in
            var row = OfferResultRow(
                changeID: change.id, metric: metric, title: index == 0 ? change.title : nil,
                live: index == 0 ? OfferResultsText.live(live) : nil, day: day
            )
            if metric.readsTrials, !change.hadOfferBefore {
                row.beforeNote = String(localized: "no offer before", comment: "kind:label · Results' before column")
            } else {
                row.before = metric.fraction(in: before)
            }
            if metric.readsTrials, !change.hasOfferAfter {
                row.afterNote = String(localized: "no offer after", comment: "kind:label · Results' after column")
            } else if let after {
                row.after = metric.fraction(in: after)
            }
            judge(&row, windows: windows, afterDays: afterPeriod?.length ?? 0, today: today)
            row.isWhatMatters = metric == .paidPerDownload && metrics.count > 1
            row.canRestore = (row.isWhatMatters || metrics.count == 1) && row.verdict == .worse && !change.restoring.isEmpty
            return row
        }
    }

    /// The numbers a change's rows read. An introductory offer adds trial
    /// → paid once a trial ended, and paid per download once there are
    /// trials or the offer is gone.
    static func metrics(for change: OfferResultChange, before: OfferCounts, after: OfferCounts?) -> [OfferMetric] {
        guard change.kind == .introductoryOffer else { return change.kind.metrics }
        var metrics: [OfferMetric] = [.trialStartsPerDownload]
        if before.trialsEnded + (after?.trialsEnded ?? 0) > 0 { metrics.append(.trialToPaid) }
        if before.trials + (after?.trials ?? 0) > 0 || !change.hasOfferAfter { metrics.append(.paidPerDownload) }
        return metrics
    }

    private static func judge(_ row: inout OfferResultRow, windows: OfferWindows, afterDays: Int, today: Date) {
        guard windows.isLive(on: today) else {
            row.verdict = .waitingToGoLive
            return
        }
        guard let after = row.after else {
            // Gone after it (no offer to read), or no settled day yet.
            if row.afterNote == nil {
                row.verdict = .tooEarly
                row.verdictNote = OfferResultsText.day(max(row.day ?? 1, 1))
            }
            return
        }
        let reading = OfferReading(after: after, before: row.before)
        if reading.isTooFew {
            row.verdict = .tooFew
            row.howSure = .notVerySure
        } else if afterDays < OfferWindows.length {
            row.verdict = .tooEarly
            row.verdictNote = OfferResultsText.day(max(row.day ?? 1, 1))
        } else {
            row.verdict = reading.verdict
            row.howSure = reading.verdict == nil ? nil : reading.howSure
        }
    }

    /// A change still in Review & Push: today's 28 days as its before.
    private static func queuedRows(_ change: OfferResultChange, reader: OfferCountsReader) -> [OfferResultRow] {
        let metric: OfferMetric = change.kind == .introductoryOffer && change.hasOfferAfter ? .trialStartsPerDownload : .paidPerDownload
        var row = OfferResultRow(changeID: change.id, metric: metric, title: change.title, live: notPushed, liveNote: inReviewAndPush)
        if let settled = reader.settledThrough {
            let lastDays = AnalyticsPeriod(ending: settled, length: OfferWindows.length)
            let counts = reader.counts(in: lastDays, product: change.product, territories: change.territoryCodes)
            if metric.readsTrials, !change.hadOfferBefore {
                row.beforeNote = String(localized: "no offer before", comment: "kind:label · Results' before column")
            } else {
                row.before = metric.fraction(in: counts)
            }
        }
        row.verdict = .waiting
        return [row]
    }

    private static var notPushed: String {
        String(localized: "Not pushed", comment: "kind:label · a change still in Review & Push")
    }

    private static var inReviewAndPush: String {
        String(localized: "in Review & Push", comment: "kind:label · where a change waits")
    }
}
