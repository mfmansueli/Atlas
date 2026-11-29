//
//  ResultChartView.swift
//  Atlas
//

import Charts
import SwiftUI

/// A result's before and after (board 98): the step day by day where the
/// change showed, a rule on the day it went live with the days after on a
/// light fill, and — dashed — the same step where it didn't change.
struct ResultChartView: View {
    let series: ResultSeries
    /// The two lines' series name, which nobody reads.
    private static let seriesKey = "series"

    private var chart: ChangeChart { series.chart }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            FlowLayout(spacing: Spacing.medium) {
                Text(chart.title).atlasTextStyle(.headline)
                legend(String(localized: "With the change", comment: "kind:label · Results chart legend")) {
                    Rectangle().fill(Palette.accent).frame(height: Metrics.resultChartLine)
                }
                if !series.comparison.isEmpty {
                    legend(String(localized: "Where it didn’t change", comment: "kind:label · Results chart legend")) {
                        Path { path in
                            path.move(to: .zero)
                            path.addLine(to: CGPoint(x: Spacing.medium, y: 0))
                        }
                        .stroke(Palette.label3, style: StrokeStyle(lineWidth: Metrics.resultChartLine, dash: Metrics.resultChartDash))
                        .frame(height: Metrics.resultChartLine)
                    }
                }
                legend(String(localized: "Went live", comment: "kind:label · Results chart legend")) {
                    Rectangle().fill(Palette.label2).frame(width: Metrics.resultChartRule)
                }
            }
            plot
                .frame(height: ChangeResultLayout.chartHeight)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(chart.accessibilityText))
        }
        .accessibilityIdentifier("results.chart")
    }

    private var plot: some View {
        Chart {
            if let last = chart.points.last, chart.points.indices.contains(chart.afterStart) {
                RectangleMark(
                    xStart: .value("Start", chart.points[chart.afterStart].day.date),
                    xEnd: .value("End", last.day.date),
                    yStart: .value("Low", series.minimum),
                    yEnd: .value("High", series.maximum)
                )
                .foregroundStyle(Palette.fill1)
            }
            ForEach(chart.points) { point in
                if let value = point.value {
                    LineMark(x: .value("Day", point.day.date), y: .value(chart.title, value), series: .value(Self.seriesKey, "change"))
                        .foregroundStyle(Palette.accent)
                        .interpolationMethod(.monotone)
                }
            }
            ForEach(series.comparison) { point in
                if let value = point.value {
                    LineMark(x: .value("Day", point.day.date), y: .value(chart.title, value), series: .value(Self.seriesKey, "comparison"))
                        .foregroundStyle(Palette.label3)
                        .lineStyle(StrokeStyle(lineWidth: Metrics.resultChartLine, dash: Metrics.resultChartDash))
                        .interpolationMethod(.monotone)
                }
            }
            RuleMark(x: .value("Live", chart.changeDay.date))
                .foregroundStyle(Palette.label2)
                .lineStyle(StrokeStyle(lineWidth: Metrics.resultChartRule))
        }
        .chartYScale(domain: series.minimum...max(series.minimum, series.maximum))
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine().foregroundStyle(Palette.separator)
                AxisValueLabel {
                    if let number = value.as(Double.self) { Text(AnalyticsText.percent(number)).monospacedDigit() }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisValueLabel(format: Date.FormatStyle(timeZone: .gmt).month(.abbreviated).day())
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
