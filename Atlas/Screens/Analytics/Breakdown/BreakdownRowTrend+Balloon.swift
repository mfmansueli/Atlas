//
//  BreakdownRowTrend+Balloon.swift
//  Atlas
//

import Foundation

/// The balloon over one point of the inspector's 90-day line: the 7 days it
/// counts and their rate. The dashed line never changes, and the line under
/// the chart gives its number, so this narrow balloon doesn't.
extension BreakdownRowTrend.Point {
    var balloon: ChartBalloonText {
        let week = AnalyticsText.range(day.adding(1 - BreakdownRowTrend.window).date, day.date)
        let arriving = isArriving ? String(localized: "Still arriving", comment: "kind:legend · Analytics chart") : nil
        guard let rate else {
            let few = String(
                localized: "Under \(BreakdownRowTrend.minimumImpressions) impressions",
                comment: "kind:hint · Break It Down inspector’s chart, why a week has no rate"
            )
            return ChartBalloonText(title: week, value: "—", note: few)
        }
        return ChartBalloonText(title: week, value: AnalyticsText.percent(rate), note: arriving)
    }
}
