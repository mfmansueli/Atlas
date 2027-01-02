//
//  RetentionWeek+Balloon.swift
//  Atlas
//

import Foundation

/// The tooltip over one week of the save rate: its days, how many of the
/// people at the cancel screen stayed in all, then with a message and with
/// none.
extension RetentionReport.Week {
    /// The lines' names, the same in the legend and in the balloon.
    static var messageName: String { String(localized: "With a message", comment: "kind:section-title") }
    static var noMessageName: String { String(localized: "No Message", comment: "kind:section-title") }

    var balloon: ChartBalloonText {
        ChartBalloonText(
            title: AnalyticsText.range(last.adding(-6).date, last.date),
            value: totalText,
            rows: [
                ChartBalloonRow(name: Self.messageName, value: valueText(withMessage, withRate), fill: Palette.accent),
                ChartBalloonRow(name: Self.noMessageName, value: valueText(noMessage, noneRate), fill: Palette.label3),
            ],
            note: [withRate, noneRate].filter { $0 != .missing }.lazy.compactMap(\.chartNote).first
        )
    }

    /// "44% stayed", of everyone who opened the cancel screen; the counts
    /// when they're too few for a rate, and a dash without anyone.
    private var totalText: String {
        let rate = Self.rate(stayed: withMessageStayed + noMessageStayed, opened: withMessageOpened + noMessageOpened)
        let share = rate.measured.map { AnalyticsText.wholePercent($0.value) } ?? rate.text
        return rate == .missing
            ? share : String(localized: "\(share) stayed", comment: "kind:label · Analytics Retention chart balloon, a share or 3 of 12")
    }

    private var withRate: AnalyticsRate { Self.rate(stayed: withMessageStayed, opened: withMessageOpened) }
    private var noneRate: AnalyticsRate { Self.rate(stayed: noMessageStayed, opened: noMessageOpened) }

    /// Missing when nobody opened the cancel screen, which isn't a small rate.
    private static func rate(stayed: Int, opened: Int) -> AnalyticsRate {
        opened > 0 ? AnalyticsStatistics.rate(count: stayed, total: opened) : .missing
    }

    /// "52% · 11 of 21", as the chart's axis writes the rate; the counts
    /// alone for a week without a point, and a dash without anyone.
    private func valueText(_ value: Double?, _ rate: AnalyticsRate) -> String {
        let counts: String? = switch rate {
        case .missing: nil
        case let .tooFew(count, total), let .moreThanTotal(count, total): Self.countsText(count, of: total)
        case let .measured(rate): Self.countsText(rate.count, of: rate.total)
        }
        guard let counts else { return "—" }
        return value.map { "\(AnalyticsText.wholePercent($0)) · \(counts)" } ?? counts
    }

    private static func countsText(_ count: Int, of total: Int) -> String {
        String(localized: "\(AnalyticsText.count(count)) of \(AnalyticsText.count(total))")
    }
}
