//
//  StabilityDaysChart.swift
//  Atlas
//

import Charts
import SwiftUI

/// Crashes per 1,000 sessions a day, for the newest version and the one
/// before, and under it which line is which. The pointer over a day shows
/// both.
struct StabilityDaysChart: View {
    let report: StabilityReport

    /// The day whose balloon shows.
    @State private var shownDay: AnalyticsDay?

    private var marks: ChartBalloonMarks<StabilityReport.Day> { ChartBalloonMarks(marks: report.days) }
    private var shown: StabilityReport.Day? { marks.mark(shownDay) }
    private var lineOpacity: Double { shown == nil ? 1 : Metrics.loopDimmedOpacity }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            chart
                .chartBalloon(
                    "analytics.stability.chart",
                    label: String(localized: "Crashes per \(AnalyticsText.thousand) sessions by day", comment: "kind:accessibility-label"),
                    marks: marks, shown: $shownDay
                ) { day, proxy in
                    proxy.column(around: day.day.date)
                } text: { report.balloon($0) }
                .frame(height: Metrics.twoPathChartHeight)
            FlowLayout(spacing: Spacing.medium) {
                ChartLegendItem(title: StabilityReport.lineName(report.latest.version), fill: Palette.errMark)
                if let previous = report.previous {
                    ChartLegendItem(title: StabilityReport.lineName(previous.version), fill: Palette.label3)
                }
            }
        }
    }

    private var chart: some View {
        Chart {
            ForEach(report.days) { day in
                if let value = day.latest {
                    LineMark(x: .value("Day", day.day.date), y: .value("Crashes", value), series: .value("Version", "latest"))
                        .foregroundStyle(Palette.errMark)
                        .opacity(lineOpacity)
                }
                if let value = day.previous {
                    LineMark(x: .value("Day", day.day.date), y: .value("Crashes", value), series: .value("Version", "previous"))
                        .foregroundStyle(Palette.label3)
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        .opacity(lineOpacity)
                }
            }
            if let shown, let value = shown.latest {
                PointMark(x: .value("Day", shown.day.date), y: .value("Crashes", value))
                    .foregroundStyle(Palette.errMark)
            }
            if let shown, let value = shown.previous {
                PointMark(x: .value("Day", shown.day.date), y: .value("Crashes", value))
                    .foregroundStyle(Palette.label3)
            }
        }
        .chartXAxis {
            // The chart's own days, in Apple's time zone.
            AxisMarks(format: AnalyticsDay.axisFormat, values: AnalyticsDay.axisDates(report.days.map(\.day), count: 5))
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel { if let rate = value.as(Double.self) { Text(AnalyticsText.perThousand(rate)) } }
            }
        }
    }
}
