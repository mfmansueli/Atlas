//
//  OfferCountsReader.swift
//  Atlas
//

import Foundation

/// Counts offer and price changes from what Analytics already downloaded
/// for one app (`PricingSalesInput`): App Analytics' downloads, Sales and
/// Trends' trials and paid starts. Apple's newest three days can still
/// rise, so nothing after `settledThrough` is counted.
struct OfferCountsReader: Sendable {
    var input: PricingSalesInput

    /// The newest day of data: App Analytics', else Sales and Trends'.
    var through: AnalyticsDay? {
        input.engagement.map(\.day).max() ?? input.events.map(\.day).max()
    }

    /// The newest day Apple has finished.
    var settledThrough: AnalyticsDay? {
        through?.adding(-AnalyticsDataset.arrivingDays)
    }

    /// The days still arriving, e.g. Nov 25–27.
    var arriving: AnalyticsPeriod? {
        through.map { AnalyticsPeriod(ending: $0, length: AnalyticsDataset.arrivingDays) }
    }

    var firstDay: AnalyticsDay? {
        input.engagement.map(\.day).min() ?? input.events.map(\.day).min()
    }

    /// Whether trials and paid starts can be read at all.
    var canReadSales: Bool {
        input.usesSalesData && input.salesState == .ready && !input.salesDays.isEmpty
    }

    /// Whether there are downloads to divide by.
    var hasDownloads: Bool { !input.engagement.isEmpty }

    /// `period`'s counts, through the settled days only. `product` limits
    /// trials to the offer's subscription; `territories` (alpha-2) limits
    /// everything to those countries.
    func counts(in period: AnalyticsPeriod, product: PricingProduct?, territories: Set<String>? = nil) -> OfferCounts {
        guard let range = settledRange(period) else { return OfferCounts() }
        var counts = OfferCounts(days: range.length)
        for fact in input.engagement where range.contains(fact.day) && Self.allows(fact.territory, territories) {
            counts.downloads += fact.downloads
        }
        for event in input.events where range.contains(event.day) && Self.allows(event.territory, territories) {
            let isOffered = product.map { PricingSalesReader.matches(subscriptionID: event.subscriptionID, name: event.subscription, product: $0) } ?? true
            add(event, isOffered: isOffered, to: &counts)
        }
        return counts
    }

    /// First downloads a week over the last 28 settled days (fewer for a
    /// newer app): "today's traffic".
    func downloadsPerWeek(territories: Set<String>? = nil) -> Double? {
        guard let settled = settledThrough else { return nil }
        let counts = counts(in: AnalyticsPeriod(ending: settled, length: OfferWindows.length), product: nil, territories: territories)
        guard counts.days > 0 else { return nil }
        return Double(counts.downloads) / Double(counts.days) * 7
    }

    /// Whether any trial began in `period`.
    func hasTrials(in period: AnalyticsPeriod) -> Bool {
        input.events.contains { $0.kind == .trialStart && period.contains($0.day) }
    }

    // MARK: - Private

    /// `period` cut to the days the reports cover and Apple has finished.
    private func settledRange(_ period: AnalyticsPeriod) -> AnalyticsPeriod? {
        guard let first = firstDay, let settled = settledThrough else { return nil }
        let range = AnalyticsPeriod(first: max(period.first, first), last: min(period.last, settled))
        return range.last >= range.first ? range : nil
    }

    private static func allows(_ territory: String, _ territories: Set<String>?) -> Bool {
        territories?.contains(territory) ?? true
    }

    /// Subscriptions' definitions (`AnalyticsDataset.totals`): a trial
    /// canceled before any paid period ended without paying.
    private func add(_ event: SubscriptionEventFact, isOffered: Bool, to counts: inout OfferCounts) {
        let quantity = max(event.quantity, 1)
        switch event.kind {
        case .trialStart:
            if isOffered { counts.trials += quantity }
        case .paidFromTrial:
            counts.allPaidFromTrial += quantity
            if isOffered {
                counts.paidFromTrial += quantity
                counts.trialsEnded += quantity
            }
        case .paidStart:
            counts.directPurchases += quantity
        case .paidFromOffer:
            counts.allPaidFromOffers += quantity
        case .cancellation where event.paidPeriods == 0:
            if isOffered { counts.trialsEnded += quantity }
        default:
            break
        }
    }
}
