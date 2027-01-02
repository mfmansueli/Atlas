//
//  FunnelChart+Balloon.swift
//  Atlas
//

import Foundation

/// The tooltip over one day of the Overview's daily chart: the day's value,
/// the counts behind it by its period's name in the legend, the long-run
/// average, and what could make the number mislead.
extension FunnelChart {
    /// The series' names, the same in the legend and in the balloon.
    static var currentName: String { String(localized: "This period", comment: "kind:section-title") }
    static var previousName: String { String(localized: "Previous period", comment: "kind:section-title") }
    static var averageName: String { String(localized: "Average of everything kept", comment: "kind:section-title") }

    func balloon(_ point: FunnelChartPoint) -> ChartBalloonText {
        let isPrevious = hasPrevious && points.prefix(currentStart).contains { $0.day == point.day }
        var rows: [ChartBalloonRow] = []
        if let counts = point.countsText {
            rows.append(ChartBalloonRow(
                name: isPrevious ? Self.previousName : Self.currentName, value: counts, fill: isPrevious ? Palette.fill2 : Palette.accent
            ))
        }
        if let average {
            rows.append(ChartBalloonRow(name: Self.averageName, value: text(average), fill: Palette.label3))
        }
        return ChartBalloonText(
            title: point.day.title, spokenTitle: point.day.spokenTitle, value: point.numberText(stage), rows: rows,
            note: point.note(stage) ?? pushed(on: point.day)
        )
    }

    /// "Pushed from Atlas: Screenshots · 8 languages and 2 more": a push that
    /// day explains a jump, when nothing else needs saying.
    private func pushed(on day: AnalyticsDay) -> String? {
        let pushed = marks.filter { $0.day == day }.sorted { $0.date < $1.date }
        guard let first = pushed.first else { return nil }
        let rest = pushed.count - 1
        return rest > 0
            ? String(
                localized: "Pushed from Atlas: \(first.title) and \(rest) more",
                comment: "kind:hint · Analytics chart balloon, several pushes that day"
            )
            : String(localized: "Pushed from Atlas: \(first.title)", comment: "kind:hint · Analytics chart balloon, what was pushed that day")
    }
}
