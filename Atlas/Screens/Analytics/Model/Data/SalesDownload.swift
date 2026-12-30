//
//  SalesDownload.swift
//  Atlas
//

import Foundation

/// What one read of Sales and Trends brought: the days it settled, and
/// their facts.
struct SalesDownload: Hashable, Sendable {
    /// Days whose event or subscriber report was read.
    var days: [AnalyticsDay] = []
    var events: [SubscriptionEventFact] = []
    var subscribers: [SubscriberFact] = []
    var activeDays: [AnalyticsDay] = []
    var active: [ActiveSubscriptionsFact] = []
    /// Days Apple has no report for (404): nothing to report, or not made
    /// yet. `SalesArchive` tells which by the day's age.
    var missingDays: [AnalyticsDay] = []
    var missingActiveDays: [AnalyticsDay] = []
    /// Days whose event report failed: left unread, so the next check
    /// asks again, while the days that did load are kept.
    var failedDays: [AnalyticsDay] = []
    /// Why the first failed day failed, with Apple's code for Details.
    var failure: AppleErrorCopy?
    /// Apple's hourly limit was reached: the days not asked for yet are
    /// among `failedDays`.
    var isRateLimited = false
}
