//
//  RetentionWeeksChart.swift
//  Atlas
//

import Charts
import SwiftUI

/// The weekly save rate with a message and with none, and under it which
/// line is which. The pointer over a week shows its days and its people.
struct RetentionWeeksChart: View {
    let weeks: [RetentionReport.Week]

    /// The week whose balloon shows, by its last day.
    @State private var shownWeek: AnalyticsDay?

    private var marks: ChartBalloonMarks<RetentionReport.Week> { ChartBalloonMarks(marks: weeks) }
    private var shown: RetentionReport.Week? { marks.mark(shownWeek) }
    private var lineOpacity: Double { shown == nil ? 1 : Metrics.loopDimmedOpacity }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(String(
                localized: "Of the people who opened the cancel screen each week, how many stayed.",
                comment: "kind:description · Analytics Retention chart"
            ))
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
            chart
                .chartBalloon(
                    "analytics.retention.chart",
                    label: String(localized: "Save rate by week, with a message and with no message", comment: "kind:accessibility-label"),
                    marks: marks, shown: $shownWeek
                ) { week, proxy in
                    proxy.column(around: week.last.date, days: 7)
                } text: { $0.balloon }
                .frame(height: Metrics.twoPathChartHeight)
            FlowLayout(spacing: Spacing.medium) {
                ChartLegendItem(title: RetentionReport.Week.messageName, fill: Palette.accent)
                ChartLegendItem(title: RetentionReport.Week.noMessageName, fill: Palette.label3)
            }
        }
    }

    private var chart: some View {
        Chart {
            ForEach(weeks) { week in
                if let value = week.withMessage {
                    LineMark(x: .value("Week", week.last.date), y: .value("Save rate", value), series: .value("Group", "with"))
                        .foregroundStyle(Palette.accent)
                        .symbol(.circle)
                        .opacity(lineOpacity)
                }
                if let value = week.noMessage {
                    LineMark(x: .value("Week", week.last.date), y: .value("Save rate", value), series: .value("Group", "none"))
                        .foregroundStyle(Palette.label3)
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        .symbol(.circle)
                        .opacity(lineOpacity)
                }
            }
            if let shown, let value = shown.withMessage {
                PointMark(x: .value("Week", shown.last.date), y: .value("Save rate", value))
                    .foregroundStyle(Palette.accent)
            }
            if let shown, let value = shown.noMessage {
                PointMark(x: .value("Week", shown.last.date), y: .value("Save rate", value))
                    .foregroundStyle(Palette.label3)
            }
        }
        .chartXAxis {
            // The weeks' own last days, in Apple's time zone.
            AxisMarks(format: AnalyticsDay.axisFormat, values: AnalyticsDay.axisDates(weeks.map(\.last), count: 4))
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel { if let fraction = value.as(Double.self) { Text(AnalyticsText.wholePercent(fraction)) } }
            }
        }
    }
}
