//
//  TwoPathDay+Balloon.swift
//  Atlas
//

import Foundation

/// The balloon over one bar of "Downloads per day": the day, its downloads,
/// the two ways they came, and whether Apple can still add to them.
extension TwoPathDay {
    /// The two ways, the same in the legend and in the balloon.
    static var pageName: String { String(localized: "From the page", comment: "kind:legend · Analytics chart") }
    static var straightName: String { String(localized: "Straight from search results", comment: "kind:legend · Analytics chart") }

    var balloon: ChartBalloonText {
        ChartBalloonText(
            title: day.title,
            spokenTitle: day.spokenTitle,
            value: totalText,
            rows: showsWays ? [
                ChartBalloonRow(name: Self.pageName, value: AnalyticsText.count(fromPage), fill: Palette.analyticsPage),
                ChartBalloonRow(name: Self.straightName, value: AnalyticsText.count(straight), fill: Palette.analyticsSearch),
            ] : [],
            note: note
        )
    }
}
