//
//  FunnelChartPoint.swift
//  Atlas
//

import Foundation

/// One day on the funnel's chart: a rate (0…1) or, for impressions, a
/// count, with what its balloon says about it. nil when the day has nothing
/// to divide by.
struct FunnelChartPoint: Hashable, Sendable, Identifiable {
    /// Why a day has no value.
    enum Gap: Hashable, Sendable {
        /// Apple's file for the day never came.
        case notSent
        /// Read before Atlas counted the downloads without a page.
        case notSplit
        /// Nobody got to the step before.
        case nothingBefore
    }

    var day: AnalyticsDay
    var value: Double?
    /// The two counts a rate divides; nil for impressions.
    var count: Int?
    var total: Int?
    var gap: Gap?
    /// Apple may still add to the day.
    var isArriving = false

    var id: AnalyticsDay { day }

    /// The day's rate as the page writes rates: its counts when they're
    /// too few for a percentage.
    var rate: AnalyticsRate { AnalyticsStatistics.rate(count: count, total: total) }
}
