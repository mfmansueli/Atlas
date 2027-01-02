//
//  FunnelChartPoint+Text.swift
//  Atlas
//

import Foundation

/// The words of the balloon over one day of a step's chart (the Overview's
/// and After Changes').
extension FunnelChartPoint {
    /// "5.4%", "1 of 40" when they're too few, "85", or a dash.
    var valueText: String {
        guard let value else { return "—" }
        return count == nil ? AnalyticsText.count(Int(value.rounded())) : rate.text
    }

    /// The tooltip's number: a count carries its unit, as the chart's title
    /// alone says it.
    func numberText(_ stage: FunnelStage) -> String {
        guard stage == .impressions, let value else { return valueText }
        let count = Int(value.rounded())
        return count == 1
            ? String(localized: "1 impression", comment: "kind:label · Analytics chart balloon, one day")
            : String(localized: "\(AnalyticsText.count(count)) impressions", comment: "kind:label · Analytics chart balloon, one day")
    }

    /// "62 of 1,148", the counts behind a percentage; nil when the number is
    /// already a count.
    var countsText: String? {
        guard gap == nil, let count, let total, !rate.isTooFew else { return nil }
        return String(localized: "\(AnalyticsText.count(count)) of \(AnalyticsText.count(total))")
    }

    /// The one thing that could make the number mislead: why there's none,
    /// that it's too small to tell, or that the day can still change.
    func note(_ stage: FunnelStage) -> String? {
        gap.flatMap { gapText($0, stage: stage) } ?? rate.chartNote ?? (isArriving ? Self.arrivingText : nil)
    }

    private static var arrivingText: String {
        String(localized: "Apple can still add to this day.", comment: "kind:hint · Analytics chart balloon, a day still arriving")
    }

    private func gapText(_ gap: Gap, stage: FunnelStage) -> String? {
        switch gap {
        case .notSent:
            String(localized: "Apple sent no file for this day.", comment: "kind:hint · Analytics chart balloon, a day without a value")
        case .notSplit:
            String(
                localized: "Atlas can’t tell who opened the page first on this day.",
                comment: "kind:hint · Analytics chart, a day read before the split"
            )
        case .nothingBefore:
            switch stage {
            case .impressions: nil
            case .pageViews: String(localized: "No impressions this day.", comment: "kind:hint · Analytics chart balloon, a day without a rate")
            case .downloads: String(localized: "No page views this day.", comment: "kind:hint · Analytics chart balloon, a day without a rate")
            case .trials: String(localized: "No downloads this day.", comment: "kind:hint · Analytics chart balloon, a day without a rate")
            case .paid: String(localized: "No trials ended this day.", comment: "kind:hint · Analytics chart balloon, a day without a rate")
            }
        }
    }
}
