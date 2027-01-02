//
//  OwnTrafficSuspect.swift
//  Atlas
//

import Foundation

/// A territory whose search traffic looks like the developer's own or a
/// tester's (board 96): its search impressions open the page many times
/// more often than everywhere else, and something else points the same
/// way (this Mac's region, where the ratings come from, few downloads per
/// page view).
struct OwnTrafficSuspect: Hashable, Sendable, Identifiable {
    /// ISO alpha-2.
    var territory: String
    /// Its search impressions, page views and the downloads from those
    /// pages in the period.
    var impressions: Int
    var pageViews: Int
    var downloads: Int
    /// Everywhere else's search numbers.
    var restImpressions: Int
    var restPageViews: Int
    var restDownloads: Int
    /// This Mac's region is the territory.
    var regionMatches = false
    /// Ratings from the territory, of all the app's ratings read.
    var ratingsFromIt = 0
    var ratingsTotal = 0
    var ratingsAverage: Double?
    /// Its page views download at a quarter of everywhere else's rate or
    /// less: people who look and don't get it.
    var fewDownloads = false

    var id: String { territory }

    var rate: Double { impressions > 0 ? Double(pageViews) / Double(impressions) : 0 }
    var restRate: Double { restImpressions > 0 ? Double(restPageViews) / Double(restImpressions) : 0 }
    /// How many times the rest's rate: 8× for Italy.
    var ratio: Double { restRate > 0 ? rate / restRate : 0 }

    /// Most of the app's ratings come from the territory.
    var ratingsComeFromIt: Bool { ratingsFromIt > 0 && ratingsFromIt * 2 >= ratingsTotal }

    /// What points the same way besides the page views.
    var supportCount: Int {
        [regionMatches, ratingsComeFromIt, fewDownloads].count(where: \.self)
    }

    /// It's a guess about who the people are, so never Sure: two other
    /// signs make it Fairly sure, one Not very sure.
    var sureness: HowSure {
        supportCount >= 2 ? .fairlySure : .notVerySure
    }
}
