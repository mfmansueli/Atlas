//
//  FunnelReport+Make.swift
//  Atlas
//

import Foundation

extension FunnelReport {
    /// The funnel of `dataset`'s last `days` days; nil without any data.
    static func make(_ dataset: AnalyticsDataset, days: Int, changes: [MeasuredChange] = []) -> FunnelReport? {
        guard let through = dataset.through, let first = dataset.firstDay else { return nil }
        let isNew = dataset.dayCount < days
        let period = isNew ? AnalyticsPeriod(first: first, last: through) : AnalyticsPeriod(ending: through, length: days)
        let previous: AnalyticsPeriod? = !isNew && period.previous.first >= first ? period.previous : nil
        let totals = dataset.totals(in: period)
        let previousTotals = previous.map { dataset.totals(in: $0) }
        let stages = dataset.sellsSubscriptions ? FunnelStage.allCases : FunnelStage.storePage
        let steps = stages.map { stage in
            step(stage, dataset: dataset, totals: totals, previousTotals: previousTotals, periods: previous.map { (period, $0) })
        }
        var report = FunnelReport(
            days: days, period: period, previous: previous, isNew: isNew, steps: steps, totals: totals, previousTotals: previousTotals,
            callout: FunnelCallout(kind: .steady, title: "", text: "")
        )
        if dataset.hasEngagement {
            report.impressionRate = AnalyticsStatistics.rate(count: totals.seenDownloads, total: totals.impressions)
            report.impressionComparison = previous.map { impressionComparison(dataset, period: period, previous: $0) }
        }
        report.callout = callout(for: report, dataset: dataset, changes: changes)
        (report.note, report.noteIsWarning) = note(for: dataset)
        return report
    }

    static func gap(for stage: FunnelStage, in dataset: AnalyticsDataset) -> FunnelGap? {
        if stage.isSales {
            switch dataset.salesState {
            case .ready: return nil
            case .needsVendorNumber: return .needsVendorNumber
            case .keyCannotRead: return .keyCannotReadSales
            case .waiting: return .salesWaiting
            }
        }
        if case let .waiting(asked) = dataset.engagementState { return .engagementWaiting(asked: asked) }
        return nil
    }

    private static func step(
        _ stage: FunnelStage, dataset: AnalyticsDataset, totals: FunnelTotals, previousTotals: FunnelTotals?,
        periods: (now: AnalyticsPeriod, before: AnalyticsPeriod)?
    ) -> FunnelStep {
        let gap = gap(for: stage, in: dataset)
        let previousGap = stage.previous.flatMap { self.gap(for: $0, in: dataset) }
        let count = gap == nil ? totals.count(stage) : nil
        var step = FunnelStep(stage: stage, count: count, gap: gap, rate: .missing)
        if gap == nil, let count, let before = previousTotals?.count(stage) {
            // Counts, impressions too: "+200%" for 3 against 1 is chance, and
            // so is a wobble no larger than one day's against the next.
            let dispersion = periods.map { dataset.dailyDispersion(stage, in: [$0.before, $0.now]) } ?? 1
            let counts = AnalyticsStatistics.compareCounts(count, previous: before, dispersion: dispersion)
            step.countComparison = counts
            step.change = counts.changeText
        }
        guard stage.previous != nil, gap == nil, previousGap == nil else { return step }
        step.rate = totals.rate(stage)
        if let previousTotals {
            step.comparison = periods.flatMap { bySource(stage, dataset: dataset, period: $0.now, previous: $0.before) }
                ?? AnalyticsStatistics.compareAllowingFew(
                    count: totals.rateCount(stage), total: totals.rateTotal(stage),
                    previousCount: previousTotals.rateCount(stage), previousTotal: previousTotals.rateTotal(stage)
                )
        }
        return step
    }

    /// A store page step against the previous period, each source at its own
    /// earlier rate: a newsletter that ended isn't a worse page. nil for the
    /// other steps, and when only one source has enough for a rate.
    private static func bySource(
        _ stage: FunnelStage, dataset: AnalyticsDataset, period: AnalyticsPeriod, previous: AnalyticsPeriod
    ) -> PeriodComparison? {
        guard stage == .pageViews || stage == .downloads else { return nil }
        var now: [String: (count: Int, total: Int)] = [:]
        var before: [String: (count: Int, total: Int)] = [:]
        for fact in dataset.engagement {
            let count = stage == .pageViews ? fact.pageViews : fact.downloads
            let total = stage == .pageViews ? fact.impressions : fact.pageViews
            if period.contains(fact.day) {
                now[fact.source, default: (0, 0)].count += count
                now[fact.source, default: (0, 0)].total += total
            } else if previous.contains(fact.day) {
                before[fact.source, default: (0, 0)].count += count
                before[fact.source, default: (0, 0)].total += total
            }
        }
        let strata = now.compactMap { source, counts -> MixStratum? in
            guard let old = before[source], old.total > 0, counts.total > 0 else { return nil }
            return MixStratum(count: counts.count, total: counts.total, referenceCount: old.count, referenceTotal: old.total)
        }
        guard strata.count > 1 else { return nil }
        let comparison = AnalyticsStatistics.compareMix(strata, minimumTotal: AnalyticsStatistics.minimumComparedTotal).comparison
        return comparison.outcome == .tooFew ? nil : comparison
    }

    /// Downloads per impression against the previous period, each source
    /// at its own earlier rate.
    static func impressionComparison(_ dataset: AnalyticsDataset, period: AnalyticsPeriod, previous: AnalyticsPeriod) -> PeriodComparison {
        var now: [String: (downloads: Int, impressions: Int)] = [:]
        var before: [String: (downloads: Int, impressions: Int)] = [:]
        for fact in dataset.engagement {
            if period.contains(fact.day) {
                now[fact.source, default: (0, 0)].downloads += fact.downloads
                now[fact.source, default: (0, 0)].impressions += fact.impressions
            } else if previous.contains(fact.day) {
                before[fact.source, default: (0, 0)].downloads += fact.downloads
                before[fact.source, default: (0, 0)].impressions += fact.impressions
            }
        }
        let strata = now.map { source, counts in
            MixStratum(
                count: counts.downloads, total: counts.impressions,
                referenceCount: before[source]?.downloads ?? 0, referenceTotal: before[source]?.impressions ?? 0
            )
        }
        return AnalyticsStatistics.compareMix(strata, minimumTotal: AnalyticsStatistics.minimumComparedTotal).comparison
    }

    private static func callout(for report: FunnelReport, dataset: AnalyticsDataset, changes: [MeasuredChange]) -> FunnelCallout {
        let name = dataset.appName
        let views = report.totals.pageViews ?? 0
        let downloads = report.totals.downloads ?? 0
        if report.isNew {
            return FunnelCallout(
                kind: .newApp,
                title: String(localized: "\(name) has \(dataset.dayCount) days of data"),
                text: String(localized: "Comparisons start after a full period. Until then: counts and rates only.")
            )
        }
        if dataset.hasEngagement, views < AnalyticsStatistics.minimumTotal || downloads < AnalyticsStatistics.minimumCount {
            return FunnelCallout(
                kind: .tooFew,
                title: String(localized: "Too few to tell"),
                text: String(
                    localized: "\(name) had \(AnalyticsText.count(views)) page views and \(AnalyticsText.count(downloads)) downloads in \(report.days) days, too few for rates. Switch to 90 days, or check the screenshots and subtitle."
                )
            )
        }
        if let worst = report.worstStep, let comparison = worst.comparison {
            let before = report.previousTotals?.fraction(worst.stage).map(AnalyticsText.percent) ?? "—"
            var actions: [FunnelCalloutAction] = []
            // The change pushed inside the period, nearest its start: the
            // likeliest cause of a drop.
            if let change = changes.filter({ report.period.contains($0.day) && $0.stage == worst.stage }).min(by: { $0.day < $1.day }) {
                actions.append(.seeChange(change.id))
            }
            if !worst.stage.isSales { actions.append(.breakDown(worst.stage == .pageViews ? .source : .territory)) }
            return FunnelCallout(
                kind: .loss(worst.stage),
                title: String(localized: "Biggest loss: \(worst.stage.rateTitle.localizedLowercase)"),
                text: String(localized: "\(worst.rate.text), down from \(before) in the previous \(report.days) days (\(comparison.outcome.title))."),
                actions: actions
            )
        }
        if !dataset.sellsSubscriptions {
            let rate = report.impressionRate.text
            return FunnelCallout(
                kind: .noSubscription,
                title: String(localized: "\(name) has no subscription: funnel ends at downloads"),
                text: String(
                    localized: "\(AnalyticsText.count(downloads)) first-time downloads. Downloads per impression: \(rate).",
                    comment: "kind:description · the Analytics funnel of an app without a subscription"
                )
            )
        }
        guard report.previous != nil else {
            return FunnelCallout(
                kind: .steady,
                title: String(localized: "No earlier period to compare yet"),
                text: String(localized: "\(name) has \(dataset.dayCount) days of data; comparing \(report.days) days needs \(report.days * 2).")
            )
        }
        if report.steps.contains(where: { $0.comparison?.outcome == .tooFew }) {
            return FunnelCallout(
                kind: .steady,
                title: String(localized: "No step is clearly worse", comment: "kind:title · the Analytics funnel, some steps too small to compare"),
                text: String(
                    localized: "Some steps have too few people to compare with the previous \(report.days) days.",
                    comment: "kind:description · the Analytics funnel, some steps too small to compare"
                )
            )
        }
        return FunnelCallout(
            kind: .steady,
            title: String(localized: "No step is worse than before"),
            text: String(localized: "Every step is about the same as the previous \(report.days) days, or better.")
        )
    }

    private static func note(for dataset: AnalyticsDataset) -> (String?, Bool) {
        guard dataset.sellsSubscriptions else { return (nil, false) }
        switch dataset.salesState {
        case .needsVendorNumber:
            return (String(localized: "Trials, paid starts and proceeds need a vendor number."), true)
        case .keyCannotRead:
            return (String(localized: "Your key’s role can’t read sales. Admin, Finance and Sales keys can."), true)
        case .waiting:
            return (String(localized: "Impressions, page views and downloads arrived. Sales come in a separate report."), false)
        case .ready:
            if case .waiting = dataset.engagementState {
                return (String(localized: "Sales arrived. Impressions, page views and downloads come in Apple’s analytics reports."), false)
            }
            let text = String(
                localized: """
                Paid starts include direct purchases; paid per trial counts only trials that ended, as Subscriptions does.
                """,
                comment: "kind:description · the note under the Analytics funnel"
            )
            return (text, false)
        }
    }
}
