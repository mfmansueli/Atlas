//
//  SampleSearchNumbers.swift
//  Atlas
//

import Foundation

/// What the sample's finding about search says, counted in the same facts
/// Analytics shows, so the finding and the page agree.
struct SampleSearchNumbers {
    /// Search's part of the app's impressions over the last 28 days.
    let share: Double
    /// Search's impressions and page views over the same days.
    let impressions: Int
    let pageViews: Int
    /// Browse's tap-through over the same days, to compare with.
    let browse: Double
    /// Search's tap-through in the 28 days before the change, and since.
    let before: Double
    let since: Double
    /// Days with numbers since the change, its own among them.
    let daysSince: Int

    var tapThrough: Double { Self.rate(pageViews, impressions) }

    init(_ facts: [EngagementFact], through: AnalyticsDay, changedOn change: AnalyticsDay) {
        func counts(_ period: AnalyticsPeriod, source: String? = nil) -> (impressions: Int, pageViews: Int) {
            facts.filter { period.contains($0.day) && (source == nil || $0.source == source) }
                .reduce(into: (0, 0)) { sum, fact in
                    sum.0 += fact.impressions
                    sum.1 += fact.pageViews
                }
        }
        let search = "App Store Search"
        let recent = AnalyticsPeriod(ending: through, length: 28)
        let all = counts(recent), own = counts(recent, source: search), browse = counts(recent, source: "App Store Browse")
        let before = counts(AnalyticsPeriod(ending: change.adding(-1), length: 28), source: search)
        let after = AnalyticsPeriod(first: change, last: through)
        let since = counts(after, source: search)
        share = Self.rate(own.impressions, all.impressions)
        impressions = own.impressions
        pageViews = own.pageViews
        self.browse = Self.rate(browse.pageViews, browse.impressions)
        self.before = Self.rate(before.pageViews, before.impressions)
        self.since = Self.rate(since.pageViews, since.impressions)
        daysSince = after.length
    }

    private static func rate(_ count: Int, _ total: Int) -> Double {
        total > 0 ? Double(count) / Double(total) : 0
    }
}
