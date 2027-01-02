//
//  ChangeChartView.swift
//  Atlas
//

import Charts
import SwiftUI

/// The measured step around a push (board 92): the 28 days before shaded,
/// the daily rate (or times shown) as a line, and a rule on the day it was pushed.
/// The pointer over a day shows what it counts.
struct ChangeChartView: View {
    let chart: ChangeChart

    /// The day whose balloon shows.
    @State private var shownDay: AnalyticsDay?

    private var marks: ChartBalloonMarks<FunnelChartPoint> { ChartBalloonMarks(marks: chart.points) }
    private var shown: FunnelChartPoint? { marks.mark(shownDay) }

    var body: some View {
        Card(padding: Spacing.medium) {
            FlowLayout(spacing: Spacing.medium) {
                Text(chart.title).atlasTextStyle(.headline)
                legend(String(localized: "\(chart.afterStart) days before", comment: "kind:label · After Changes chart legend")) {
                    Rectangle().fill(Palette.fill2)
                }
                legend(chart.lineName) {
                    Rectangle().fill(Palette.accent).frame(height: 2)
                }
                legend(ChangeChart.pushName) {
                    Rectangle().fill(Palette.label2).frame(width: 1)
                }
            }
            plot
                .chartBalloon("analytics.changes.chart.plot", label: chart.accessibilityText, marks: marks, shown: $shownDay) { point, proxy in
                    proxy.column(around: point.day.date)
                } text: { chart.balloon($0) }
                .frame(height: ChangeResultLayout.chartHeight)
        }
        .accessibilityIdentifier("analytics.changes.chart")
    }

    private var plot: some View {
        Chart {
            if let first = chart.points.first, chart.points.indices.contains(chart.afterStart) {
                RectangleMark(
                    xStart: .value("Start", first.day.date),
                    xEnd: .value("End", chart.points[chart.afterStart].day.date),
                    yStart: .value("Low", chart.minimum),
                    yEnd: .value("High", chart.maximum)
                )
                .foregroundStyle(Palette.fill1)
            }
            ForEach(chart.points) { point in
                if let value = point.value {
                    LineMark(x: .value("Day", point.day.date), y: .value(chart.title, value))
                        .foregroundStyle(Palette.accent)
                        .interpolationMethod(.monotone)
                        .opacity(shown == nil ? 1 : Metrics.loopDimmedOpacity)
                }
            }
            RuleMark(x: .value("Pushed", chart.changeDay.date))
                .foregroundStyle(Palette.label2)
                .opacity(shown == nil || shown?.day == chart.changeDay ? 1 : Metrics.loopDimmedOpacity)
            if let shown, let value = shown.value {
                PointMark(x: .value("Day", shown.day.date), y: .value(chart.title, value))
                    .foregroundStyle(Palette.accent)
            }
        }
        .chartYScale(domain: chart.minimum...chart.maximum)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine().foregroundStyle(Palette.separator)
                AxisValueLabel {
                    if let number = value.as(Double.self) { Text(chart.text(number)).monospacedDigit() }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: AnalyticsDay.axisDates(chart.points.map(\.day), count: 4)) { _ in
                AxisValueLabel(format: AnalyticsDay.axisFormat)
            }
        }
    }

    private func legend(_ title: String, @ViewBuilder swatch: () -> some View) -> some View {
        HStack(spacing: Spacing.xSmall) {
            swatch().frame(width: Spacing.medium, height: Spacing.small)
            Text(title).atlasTextStyle(.subheadline).foregroundStyle(Palette.label2)
        }
        .accessibilityElement(children: .combine)
    }
}
