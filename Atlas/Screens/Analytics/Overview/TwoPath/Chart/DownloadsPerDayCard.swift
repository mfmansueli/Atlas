//
//  DownloadsPerDayCard.swift
//  Atlas
//

import Charts
import SwiftUI

/// "Downloads per day" (board 95): each bar stacks the downloads from the
/// page (analytics.page) and the ones straight from search results
/// (analytics.search); the newest 3 days, still arriving, are hatched
/// (chart.pending) so a short last bar never reads as a drop. The pointer
/// over a bar, or VoiceOver moving through them, shows that day's numbers.
struct DownloadsPerDayCard: View {
    let report: TwoPathReport
    /// The day whose balloon shows.
    @State private var shownDay: AnalyticsDay?

    /// `shownDay` starts with a balloon open (DEBUG scenes).
    init(report: TwoPathReport, shownDay: AnalyticsDay? = nil) {
        self.report = report
        _shownDay = State(initialValue: shownDay)
    }

    private var marks: ChartBalloonMarks<TwoPathDay> { ChartBalloonMarks(marks: report.days) }
    private var shown: TwoPathDay? { marks.mark(shownDay) }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(String(localized: "Downloads per day", comment: "kind:card-title · Analytics"))
                    .atlasTextStyle(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(String(
                    localized: "Each bar is one day. Some people open the page first, others tap Get straight in the results.",
                    comment: "kind:description · Analytics chart"
                ))
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
            }
            chart
                .chartBalloon("analytics.twoPath.chart", label: spoken, marks: marks, shown: $shownDay) { day, proxy in
                    proxy.column(from: day.day.date, to: day.day.adding(1).date)
                } text: { $0.balloon }
                .frame(height: Metrics.twoPathChartHeight)
            FlowLayout(spacing: Spacing.medium) {
                ChartLegendItem(title: TwoPathDay.pageName, fill: Palette.analyticsPage)
                ChartLegendItem(title: TwoPathDay.straightName, fill: Palette.analyticsSearch)
                if report.days.contains(where: \.isArriving) {
                    ChartLegendItem(
                        title: String(localized: "Still arriving", comment: "kind:legend · Analytics chart"), fill: Palette.chartPending
                    )
                }
            }
        }
        .accessibilityIdentifier("analytics.twoPath.chartCard")
    }

    private var chart: some View {
        Chart(report.days) { day in
            BarMark(x: Self.day(day), y: .value("Downloads", day.fromPage))
                .foregroundStyle(day.isArriving ? AnyShapeStyle(Palette.chartPending) : AnyShapeStyle(Palette.analyticsPage))
                .opacity(opacity(of: day))
            BarMark(x: Self.day(day), y: .value("Downloads", day.straight))
                .foregroundStyle(day.isArriving ? AnyShapeStyle(Palette.chartPending) : AnyShapeStyle(Palette.analyticsSearch))
                .opacity(opacity(of: day))
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 7, calendar: .gmtGregorian)) { _ in
                AxisValueLabel(format: AnalyticsDay.axisFormat, centered: false)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3))
        }
    }

    /// Apple's days are UTC: in the Mac's own time zone a bar west of
    /// Greenwich would sit under the day before.
    private static func day(_ day: TwoPathDay) -> PlottableValue<Date> {
        .value("Day", day.day.date, unit: .day, calendar: .gmtGregorian)
    }

    /// The other bars step back while one is described.
    private func opacity(of day: TwoPathDay) -> Double {
        shown == nil || shown == day ? 1 : Metrics.loopDimmedOpacity
    }

    /// "Downloads per day, Nov 6–27: 19 from the page, 9 straight from
    /// search results. Nov 25–27 still arriving."
    private var spoken: String {
        let (page, search) = (AnalyticsText.count(report.fromPage), AnalyticsText.count(report.straight))
        let head = String(
            localized: "Downloads per day, \(report.period.text): \(page) from the page, \(search) straight from search results.",
            comment: "kind:accessibility-label · Analytics chart"
        )
        return [head, report.arrivingText].compactMap(\.self).joined(separator: " ")
    }
}
