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
            var impressions = 0, pageViews = 0, downloads = 0, seenPageViews = 0, seenDownloads = 0
            var inputs = EngagementInputs()
            for fact in engagement where period.contains(fact.day) && filter.matches(fact) {
                impressions += fact.impressions
                pageViews += fact.pageViews
                downloads += fact.downloads
                if fact.isSeenFirst {
                    seenPageViews += fact.pageViews
                    seenDownloads += fact.downloads
                }
                inputs.add(fact)
            }
            totals.impressions = impressions
            totals.pageViews = pageViews
            totals.downloads = downloads
            totals.seenPageViews = seenPageViews
            totals.seenDownloads = seenDownloads
            inputs.isComplete = !daysWithoutInputs.contains { period.contains($0) }
            totals.inputs = inputs
        }
        guard hasSales, filter.allowsSales else { return totals }
        var trials = 0, converted = 0, lapsed = 0, direct = 0, offerStarts = 0, fromOffers = 0
        for event in events where period.contains(event.day) && filter.matches(territory: event.territory, device: event.device) {
            switch event.kind {
            case .trialStart: trials += event.quantity
            case .paidFromTrial: converted += event.quantity
            case .paidStart: direct += event.quantity
            case .offerStart: offerStarts += event.quantity
            case .paidFromOffer: fromOffers += event.quantity
            // A trial canceled before any paid period ended without paying
            // (Subscriptions' `trialOutcome`).
            case .cancellation where event.paidPeriods == 0: lapsed += event.quantity
            default: break
            }
        }
        totals.trials = trials
        totals.paid = converted + direct + fromOffers
        totals.paidFromTrial = converted
        totals.trialsEnded = converted + lapsed
        totals.directPurchases = direct
        totals.paidFromOffers = fromOffers
        totals.starts = trials + direct + offerStarts
        let charges = subscribers.filter { period.contains($0.day) && filter.matches(territory: $0.territory, device: $0.device) }
        totals.proceeds = charges.reduce(Decimal(0)) { $0 + $1.proceeds }
        totals.charges = charges.reduce(0) { $0 + $1.charges }
        return totals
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
