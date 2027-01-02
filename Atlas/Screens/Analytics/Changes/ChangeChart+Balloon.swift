//
//  ChangeChart+Balloon.swift
//  Atlas
//

import Foundation

/// The tooltip over one day of After Changes' chart: the day's value, the
/// counts behind it by the line's name in the legend, and what could make it
/// mislead, the push's own day too.
extension ChangeChart {
    /// The line's name, the same in the legend and in the balloon.
    var lineName: String {
        isCount
            ? String(localized: "Times a day", comment: "kind:label · After Changes chart legend")
            : String(localized: "Daily rate", comment: "kind:label · After Changes chart legend")
    }

    static var pushName: String { String(localized: "Pushed from Atlas", comment: "kind:label · After Changes chart legend") }

    func balloon(_ point: FunnelChartPoint) -> ChartBalloonText {
        ChartBalloonText(
            title: point.day.title, spokenTitle: point.day.spokenTitle, value: point.numberText(stage),
            rows: point.countsText.map { [ChartBalloonRow(name: lineName, value: $0, fill: Palette.accent)] } ?? [],
            note: point.note(stage) ?? (point.day == changeDay ? Self.pushName : nil)
        )
    }
}
