//
//  TwoPathDay.swift
//  Atlas
//

import Foundation

/// One bar of "Downloads per day" (board 95): the downloads from the page
/// and the ones straight from search results, and whether Apple may still
/// add to the day.
struct TwoPathDay: Hashable, Sendable, Identifiable {
    var day: AnalyticsDay
    var fromPage: Int
    var straight: Int
    var isArriving: Bool
    /// False for a day read before Atlas counted the downloads without a
    /// page: all of them read as from the page, so the two ways aren't said.
    var saysWhichWay = true

    var id: AnalyticsDay { day }
    var total: Int { fromPage + straight }
}
