//
//  DownloadsPerDayCard.swift
//  Atlas
//

import Charts
import SwiftUI

/// "Downloads per day" (board 95): each bar stacks the downloads from the
/// page (analytics.page) and the ones straight from search results
/// (analytics.search); the newest 3 days, still arriving, are hatched
/// (chart.pending) so a short last bar never reads as a drop.
struct DownloadsPerDayCard: View {
    let report: TwoPathReport

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(String(localized: "Downloads per day", comment: "kind:card-title · Analytics"))
                    .atlasTextStyle(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(String(localized: "Each bar splits the two ways. Hatched days are still arriving.", comment: "kind:description · Analytics chart"))
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            chart
                .frame(height: Metrics.twoPathChartHeight)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(spoken))
                .accessibilityIdentifier("analytics.twoPath.chart")
            FlowLayout(spacing: Spacing.medium) {
                legend(String(localized: "From the page", comment: "kind:legend · Analytics chart"), fill: Palette.analyticsPage)
                legend(String(localized: "Straight from search results", comment: "kind:legend · Analytics chart"), fill: Palette.analyticsSearch)
                if report.days.contains(where: \.isArriving) {
                    legend(String(localized: "Still arriving", comment: "kind:legend · Analytics chart"), fill: Palette.chartPending)
                }
            }
        }
        .accessibilityIdentifier("analytics.twoPath.chartCard")
    }

    private var chart: some View {
        Chart(report.days) { day in
            BarMark(x: .value("Day", day.day.date, unit: .day), y: .value("Downloads", day.fromPage))
                .foregroundStyle(day.isArriving ? AnyShapeStyle(Palette.chartPending) : AnyShapeStyle(Palette.analyticsPage))
            BarMark(x: .value("Day", day.day.date, unit: .day), y: .value("Downloads", day.straight))
                .foregroundStyle(day.isArriving ? AnyShapeStyle(Palette.chartPending) : AnyShapeStyle(Palette.analyticsSearch))
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                AxisValueLabel(format: .dateTime.month(.abbreviated).day(), centered: false)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3))
        }
    }

    private func legend(_ title: String, fill: some ShapeStyle) -> some View {
        HStack(spacing: Spacing.xxSmall) {
            RoundedRectangle(cornerRadius: Radius.flag / 2)
                .fill(fill)
                .frame(width: Spacing.small, height: Spacing.small)
                .accessibilityHidden(true)
            Text(title)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
        }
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
