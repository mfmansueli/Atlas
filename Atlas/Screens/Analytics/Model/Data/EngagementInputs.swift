//
//  EngagementInputs.swift
//  Atlas
//

import Foundation

/// What Apple's reports say beside the funnel's counts, over some days:
/// where Get was tapped, where first-time downloads started, media views
/// and the unique counts. The assistant reads them; the funnel doesn't.
struct EngagementInputs: Hashable, Sendable {
    /// Taps on Get straight from search or browse results.
    var getTapsFromResults = 0
    /// Taps on Get on the product page or the sheet other apps show.
    var getTapsOnPage = 0
    /// First-time downloads with no page before them.
    var downloadsWithoutPage = 0
    var mediaViews = 0
    var uniqueImpressions = 0
    var uniquePageViews = 0
    /// False when some of the days were read before Atlas kept these: their
    /// zeros mean "not read", not "none".
    var isComplete = true

    mutating func add(_ fact: EngagementFact) {
        getTapsFromResults += fact.getTapsFromResults
        getTapsOnPage += fact.getTapsOnPage
        downloadsWithoutPage += fact.downloadsWithoutPage
        mediaViews += fact.mediaViews
        uniqueImpressions += fact.uniqueImpressions
        uniquePageViews += fact.uniquePageViews
    }

    static func sum(_ facts: [EngagementFact]) -> EngagementInputs {
        var inputs = EngagementInputs()
        for fact in facts {
            inputs.add(fact)
        }
        return inputs
    }
}
