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
        let sources = previous.map { previous in
            Dictionary(uniqueKeysWithValues: StoreRate.allCases.map { rate in
                (rate, RatePart.parts(rate, of: dataset.engagement, period: period, previous: previous, by: \.source))
            })
        }
        let steps = stages.map { stage in
            step(
                stage, dataset: dataset, totals: totals, previousTotals: previousTotals, periods: previous.map { (period, $0) },
                sources: StoreRate(stage).flatMap { sources?[$0] }
            )
        }
        var report = FunnelReport(
            days: days, period: period, previous: previous, isNew: isNew, steps: steps, totals: totals, previousTotals: previousTotals,
            callout: FunnelCallout(kind: .steady, title: "", text: "")
        )
        if dataset.hasEngagement {
            report.impressionRate = AnalyticsStatistics.rate(count: totals.seenDownloads, total: totals.impressions)
            report.impressionComparison = sources?[.downloadsPerImpression].map { parts in
                AnalyticsStatistics.compareMix(parts.map(\.stratum), minimumTotal: AnalyticsStatistics.minimumComparedTotal).comparison
            }
            report.channelMix = sources.flatMap { channelMix($0, knowsPageDownloads: !report.lacksPageDownloads) }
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
        periods: (now: AnalyticsPeriod, before: AnalyticsPeriod)?, sources: [RatePart<String>]?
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
        // A day that says which downloads opened the page is never compared
        // with one that doesn't: no comparison rather than a wrong one.
        let isUnknown = stage == .downloads && (totals.lacksPageDownloads || previousTotals?.lacksPageDownloads == true)
        if let previousTotals, !isUnknown {
            step.comparison = sources.map(bySource)
                ?? AnalyticsStatistics.compareAllowingFew(
                    count: totals.rateCount(stage), total: totals.rateTotal(stage),
                    previousCount: previousTotals.rateCount(stage), previousTotal: previousTotals.rateTotal(stage)
                )
        }
        return step
    }

    /// A store page step against the previous period, each source at its own
    /// earlier rate: a newsletter that ended, or began, isn't a worse page.
    /// Only the sources there were in both periods are compared, all of them
    /// together when they're too few for that.
    private static func bySource(_ parts: [RatePart<String>]) -> PeriodComparison {
        let shared = parts.filter(\.isShared)
        if shared.count > 1 {
            let mix = AnalyticsStatistics.compareMix(shared.map(\.stratum), minimumTotal: AnalyticsStatistics.minimumComparedTotal).comparison
            if mix.outcome != .tooFew { return mix }
        }
        return AnalyticsStatistics.compareAllowingFew(
            count: shared.reduce(0) { $0 + $1.count }, total: shared.reduce(0) { $0 + $1.total },
            previousCount: shared.reduce(0) { $0 + $1.previousCount }, previousTotal: shared.reduce(0) { $0 + $1.previousTotal }
        )
    }

    /// The first of the store page's rates, in the funnel's order, that fell
    /// only because of where people came from. Days that don't say which
    /// downloads opened the page would read as a rate that fell.
    private static func channelMix(_ sources: [StoreRate: [RatePart<String>]], knowsPageDownloads: Bool) -> ChannelMix? {
        for rate in StoreRate.allCases where knowsPageDownloads || rate != .downloads {
            if let mix = ChannelMix.make(rate, parts: sources[rate] ?? []) { return mix }
        }
        return nil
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
        // A rate fell, but no source did: where people came from changed.
        if let mix = report.channelMix {
            return FunnelCallout(kind: .steady, title: mix.title, text: mix.text, actions: [.breakDown(.source)])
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
        if report.lacksPageDownloads {
            return FunnelCallout(
                kind: .steady,
                title: String(localized: "No step is clearly worse", comment: "kind:title · the Analytics funnel, some steps too small to compare"),
                text: EngagementInputs.incompleteText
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
