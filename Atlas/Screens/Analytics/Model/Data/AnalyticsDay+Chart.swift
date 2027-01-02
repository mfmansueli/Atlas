//
//  AnalyticsDay+Chart.swift
//  Atlas
//

import Foundation

/// How the charts write Apple's days. They're UTC: written in the Mac's own
/// time zone, every day west of Greenwich would read as the day before.
extension AnalyticsDay {
    /// "Dec 16", under a chart.
    static var axisFormat: Date.FormatStyle {
        Date.FormatStyle(timeZone: .gmt).month(.abbreviated).day()
    }

    /// "Wednesday, December 16", over a chart's tooltip.
    var title: String {
        date.formatted(Self.wholeFormat.weekday(.wide))
    }

    /// "December 16", as VoiceOver reads the tooltip.
    var spokenTitle: String {
        date.formatted(Self.wholeFormat)
    }

    private static var wholeFormat: Date.FormatStyle {
        Date.FormatStyle(timeZone: .gmt).month(.wide).day()
    }

    /// The days written under a chart of `days`: about `count`, evenly
    /// apart from the first. Real days of the chart, because Charts' own
    /// dates fall on the Mac's midnight, between two of Apple's days.
    static func axisDates(_ days: [AnalyticsDay], count: Int) -> [Date] {
        guard count > 0 else { return [] }
        let step = max(1, Int((Double(days.count) / Double(count)).rounded(.up)))
        return stride(from: 0, to: days.count, by: step).map { days[$0].date }
    }
}
