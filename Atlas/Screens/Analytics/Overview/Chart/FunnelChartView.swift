//
//  FunnelChartView.swift
//  Atlas
//

import Charts
import SwiftUI

/// The selected step over time: the previous period shaded, the line, the
/// long-run average dashed, and a rule for each push from Atlas. The
/// pointer over a day shows what it counts.
struct FunnelChartView: View {
    let chart: FunnelChart
    let onSelectChange: (MeasuredChange) -> Void

    /// The day whose balloon shows.
    @State private var shownDay: AnalyticsDay?

    private var marks: ChartBalloonMarks<FunnelChartPoint> { ChartBalloonMarks(marks: chart.points) }
    private var shown: FunnelChartPoint? { marks.mark(shownDay) }

    var body: some View {
        Card(padding: Spacing.medium) {
            FlowLayout(spacing: Spacing.medium) {
                Text(chart.title).font(.body.weight(.semibold))
                if chart.hasPrevious { legend(FunnelChart.previousName) { Rectangle().fill(Palette.fill2) } }
                legend(FunnelChart.currentName) { Rectangle().fill(Palette.accent).frame(height: 2) }
                if chart.average != nil {
                    legend(FunnelChart.averageName) { Rectangle().fill(Palette.label3).frame(height: 1) }
                }
                if !chart.marks.isEmpty {
                    legend(String(localized: "Pushed from Atlas")) { Rectangle().fill(Palette.label2).frame(width: 1) }
                }
            }
            if chart.isEmpty {
                Text(chart.gap?.chartText ?? chart.note ?? String(localized: "Nothing to chart in these days."))
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .frame(maxWidth: .infinity, minHeight: 170)
            } else {
                plot
                    .chartBalloon("analytics.funnel.chart.plot", label: chart.accessibilityText, marks: marks, shown: $shownDay) { point, proxy in
                        proxy.column(around: point.day.date)
                    } text: { chart.balloon($0) }
                    .frame(height: 170)
                pushes
                if let note = chart.note {
                    Text(note)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("analytics.funnel.chart.note")
                }
            }
            Text("Click a step above to chart it. Click a mark to see how that push did.", comment: "kind:footnote · Analytics Overview chart")
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
        }
        .accessibilityIdentifier("analytics.funnel.chart")
    }

    private var plot: some View {
        Chart {
            if chart.hasPrevious, let first = chart.points.first, chart.points.indices.contains(chart.currentStart) {
                RectangleMark(
                    xStart: .value("Start", first.day.date),
                    xEnd: .value("End", chart.points[chart.currentStart].day.date),
                    yStart: .value("Low", chart.minimum),
                    yEnd: .value("High", chart.maximum)
                )
                .foregroundStyle(Palette.fill1)
            }
            line
            if let average = chart.average {
                RuleMark(y: .value("Average", average))
                    .foregroundStyle(Palette.label3)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
            ForEach(chart.marks) { mark in
                RuleMark(x: .value("Pushed", mark.day.date))
                    .foregroundStyle(Palette.label2)
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .opacity(shown == nil || shown?.day == mark.day ? 1 : Metrics.loopDimmedOpacity)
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

    /// The line steps back while one of its days is described, and that
    /// day gets a dot.
    @ChartContentBuilder
    private var line: some ChartContent {
        ForEach(chart.points) { point in
            if let value = point.value {
                LineMark(x: .value("Day", point.day.date), y: .value(chart.title, value))
                    .foregroundStyle(Palette.accent)
                    .lineStyle(StrokeStyle(lineWidth: 1.8))
                    .interpolationMethod(.monotone)
                    .opacity(shown == nil ? 1 : Metrics.loopDimmedOpacity)
            }
        }
        if let shown, let value = shown.value {
            PointMark(x: .value("Day", shown.day.date), y: .value(chart.title, value))
                .foregroundStyle(Palette.accent)
        }
    }

    /// The pushes on the timeline, as chips that open each one's result.
    @ViewBuilder
    private var pushes: some View {
        if !chart.marks.isEmpty {
            FlowLayout(spacing: Spacing.xSmall) {
                ForEach(chart.marks.sorted { $0.date < $1.date }) { mark in
                    Button {
                        onSelectChange(mark)
                    } label: {
                        Text("\(AnalyticsText.day(mark.date)) · \(mark.shortTitle)")
                            .font(.subheadline)
                            .monospacedDigit()
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.regular)
                    .help("\(mark.title) · pushed from Atlas")
                    .accessibilityLabel(Text("\(AnalyticsText.day(mark.date)), \(mark.title). Open its result"))
                }
            }
        }
    }

    private func legend(_ title: String, @ViewBuilder swatch: () -> some View) -> some View {
        HStack(spacing: 5) {
            swatch().frame(width: 12, height: 8)
            Text(title).font(.subheadline).foregroundStyle(Palette.label2)
        }
        .accessibilityElement(children: .combine)
    }
}
