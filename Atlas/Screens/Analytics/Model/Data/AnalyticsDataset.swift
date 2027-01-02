//
//  AnalyticsDataset.swift
//  Atlas
//

import Foundation

/// Everything Analytics knows about one app: its facts, and what's missing
/// and why. Every view is computed from it.
struct AnalyticsDataset: Hashable, Sendable {
    var appID: StoreApp.ID
    var appName: String
    var engagement: [EngagementFact] = []
    var pages: [EngagementFact] = []
    /// Days of `engagement` read by an older Atlas, without Get taps, media
    /// views or downloads without a page: those zeros mean "not read".
    var daysWithoutInputs: Set<AnalyticsDay> = []
    var events: [SubscriptionEventFact] = []
    var subscribers: [SubscriberFact] = []
    var active: [ActiveSubscriptionsFact] = []
    /// The days whose sales files were read: a zero on any other day only
    /// means "not read". nil when it isn't known, and every day counts.
    var salesDays: Set<AnalyticsDay>?
    /// The newer reports: retention, subscribers by page, crashes, deletions…
    var reports = ReportsArchive()
    /// Apple's weekly and monthly files, on their own: no total of days has
    /// them in it.
    var periods = PeriodArchive()
    /// Billing Grace Period; nil until read.
    var gracePeriod: GracePeriodSetting?
    var engagementState: EngagementState = .ready
    var salesState: SalesState = .ready
    /// Whether the app sells a subscription; without one the funnel ends
    /// at downloads.
    var sellsSubscriptions = true
    /// Territories the person left out as their own or test traffic
    /// (board 96), ISO alpha-2, sorted: not in `engagement`, the sales
    /// facts or the newer reports, so every total Atlas makes leaves them
    /// out. Apple's reports keep them.
    var leftOut: [String] = []
    /// The left-out territories' store-page facts, for Break It Down's
    /// greyed rows only.
    var leftOutEngagement: [EngagementFact] = []

    /// Apple says a day's numbers are complete within three days: the
    /// newest three can still rise.
    static let arrivingDays = 3

    /// The newest day of store-page data, else of sales. It and the two
    /// before it are still arriving (`arriving`).
    var through: AnalyticsDay? {
        // By index: copying tens of thousands of facts to compare a day is slow.
        engagement.indices.lazy.map { engagement[$0].day }.max() ?? events.indices.lazy.map { events[$0].day }.max()
    }

    /// The newest days, whose numbers Apple may still add to; nil without
    /// data.
    var arriving: AnalyticsPeriod? {
        through.map { AnalyticsPeriod(ending: $0, length: Self.arrivingDays) }
    }

    /// The newest day Apple has finished: three days before `through`.
    var settledThrough: AnalyticsDay? {
        through?.adding(-Self.arrivingDays)
    }

    func isArriving(_ day: AnalyticsDay) -> Bool {
        arriving?.contains(day) ?? false
    }

    var firstDay: AnalyticsDay? {
        engagement.indices.lazy.map { engagement[$0].day }.min() ?? events.indices.lazy.map { events[$0].day }.min()
    }

    /// Days of data so far, for an app that has less than a period.
    var dayCount: Int {
        guard let first = firstDay, let last = through else { return 0 }
        return last.number - first.number + 1
    }

    var hasEngagement: Bool { engagementState == .ready && !engagement.isEmpty }
    var hasSales: Bool { salesState == .ready && sellsSubscriptions }
}
