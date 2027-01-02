//
//  StabilityReport+Balloon.swift
//  Atlas
//

import Foundation

/// The tooltip over one day of "Crashes per 1,000 sessions, by day": the
/// latest version's rate, both versions' by their names in the legend, and
/// whether the day had too few sessions to say much.
extension StabilityReport {
    /// A line's name, the same in the legend and in the balloon.
    static func lineName(_ version: String) -> String {
        String(localized: "Version \(version)", comment: "kind:chip")
    }

    func balloon(_ day: Day) -> ChartBalloonText {
        var rows: [ChartBalloonRow] = []
        var sessions = [day.latestSessions]
        if let previous {
            rows = [
                ChartBalloonRow(name: Self.lineName(latest.version), value: Self.rateText(day.latest), fill: Palette.errMark),
                ChartBalloonRow(name: Self.lineName(previous.version), value: Self.rateText(day.previous), fill: Palette.label3),
            ]
            sessions.append(day.previousSessions)
        }
        let isFew = sessions.contains { $0 > 0 && $0 < AnalyticsStatistics.minimumTotal }
        let few = String(
            localized: "Under \(AnalyticsStatistics.minimumTotal) sessions: one crash moves the rate a lot.",
            comment: "kind:hint · Analytics Stability chart balloon"
        )
        return ChartBalloonText(
            title: day.day.title, spokenTitle: day.day.spokenTitle, value: Self.numberText(day.latest), rows: rows, note: isFew ? few : nil
        )
    }

    /// As the chart's axis writes it.
    private static func rateText(_ rate: Double?) -> String {
        rate.map(AnalyticsText.perThousand) ?? noSessions
    }

    private static var noSessions: String { String(localized: "No sessions", comment: "kind:label · Analytics Stability chart balloon") }

    private static func numberText(_ rate: Double?) -> String {
        guard let rate else { return noSessions }
        return String(localized: "\(AnalyticsText.perThousand(rate)) per \(AnalyticsText.thousand) sessions", comment: "kind:label · Analytics Stability chart balloon")
    }
}
