//
//  OfferResultsEvaluator+Trials.swift
//  Atlas
//

import Foundation

/// The trials card: since the current introductory offer went live (at
/// most the last 28 settled days), against the 28 days before it; with no
/// offer Atlas pushed but trials in the reports, the last 28 days against
/// the 28 before.
extension OfferResultsEvaluator {
    static func trials(changes: [OfferResultChange], reader: OfferCountsReader, today: Date) -> TrialsSummary? {
        guard let settled = reader.settledThrough, let scope = trialsScope(changes: changes, reader: reader, settled: settled, today: today) else {
            return nil
        }
        let after = reader.counts(in: scope.period, product: scope.change?.product)
        let before = reader.counts(in: scope.before, product: scope.change?.product)
        let comparesTrials = scope.change?.hadOfferBefore ?? true
        let starts = OfferReading(
            after: OfferMetric.trialStartsPerDownload.fraction(in: after),
            before: comparesTrials ? OfferMetric.trialStartsPerDownload.fraction(in: before) : nil
        )
        let tiles = [
            OfferTile(metric: .trialStartsPerDownload, reading: starts, hint: OfferResultsText.hint(starts.after, arriving: reader.arriving)),
            trialToPaidTile(after: after, before: comparesTrials ? before : nil),
            readingTile(.paidWithoutTrial, after: after, before: before),
        ]
        return TrialsSummary(
            title: OfferResultsText.trialsTitle(starts),
            why: OfferResultsText.trialsWhy(starts.after, period: scope.period),
            tiles: tiles,
            timeToAnswer: TimeToAnswer.estimate(starts, downloadsPerWeek: reader.downloadsPerWeek()),
            period: scope.period,
            changeID: scope.change?.id
        )
    }

    /// The offer read, the days after it and the days before.
    private static func trialsScope(
        changes: [OfferResultChange], reader: OfferCountsReader, settled: AnalyticsDay, today: Date
    ) -> (change: OfferResultChange?, period: AnalyticsPeriod, before: AnalyticsPeriod)? {
        let lastDays = AnalyticsPeriod(ending: settled, length: OfferWindows.length)
        let current = changes.first { change in
            change.kind == .introductoryOffer && change.hasOfferAfter && (change.windows?.isLive(on: today) ?? false)
        }
        if let current, let windows = current.windows {
            guard settled >= windows.firstAfter else { return nil }
            return (current, AnalyticsPeriod(first: max(windows.firstAfter, lastDays.first), last: settled), windows.before)
        }
        guard reader.hasTrials(in: lastDays) else { return nil }
        return (nil, lastDays, lastDays.previous)
    }

    /// "—" and "Starts with the first trial" until a trial ends.
    private static func trialToPaidTile(after: OfferCounts, before: OfferCounts?) -> OfferTile {
        guard after.trialsEnded > 0 else {
            return OfferTile(
                metric: .trialToPaid, reading: nil,
                hint: String(localized: "Starts with the first trial", comment: "kind:hint · trial → paid before any trial ended")
            )
        }
        return readingTile(.trialToPaid, after: after, before: before)
    }

    private static func readingTile(_ metric: OfferMetric, after: OfferCounts, before: OfferCounts?) -> OfferTile {
        let reading = OfferReading(after: metric.fraction(in: after), before: before.map(metric.fraction(in:)))
        return OfferTile(metric: metric, reading: reading, hint: reading.after.ofText)
    }
}
