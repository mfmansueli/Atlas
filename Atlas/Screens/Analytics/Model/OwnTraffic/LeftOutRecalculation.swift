//
//  LeftOutRecalculation.swift
//  Atlas
//

import Foundation

/// Where leaving a territory out stands (board 96): Atlas works every
/// total out again on the next turn of the main loop, so a large app's
/// page shows "Recalculating without Italy…" instead of freezing. It fails
/// when the period's store-page facts don't name territories (the country
/// report wasn't read): the answer is kept and the next refresh tries
/// again.
enum LeftOutRecalculation: Hashable, Sendable {
    case idle
    /// ISO alpha-2.
    case recalculating(String)
    case failed(String, period: AnalyticsPeriod?)

    var isRecalculating: Bool {
        if case .recalculating = self { return true }
        return false
    }

    /// "Recalculating without Italy…".
    var lineText: String? {
        guard case let .recalculating(code) = self else { return nil }
        let name = AnalyticsDataset.territoryName(code)
        return String(localized: "Recalculating without \(name)…", comment: "kind:loading · Analytics own traffic")
    }

    // MARK: - Failed

    var failureTitle: String? {
        guard case let .failed(code, _) = self else { return nil }
        let name = AnalyticsDataset.territoryName(code)
        return String(localized: "Couldn’t recalculate without \(name).", comment: "kind:error · Analytics own traffic")
    }

    var failureMessage: String? {
        guard case let .failed(code, _) = self else { return nil }
        let name = AnalyticsDataset.territoryName(code)
        return String(
            localized: "\(name) is still counted; your answer is kept and Atlas tries again on the next refresh.",
            comment: "kind:error · Analytics own traffic"
        )
    }

    var failureDetails: String? {
        guard case let .failed(_, period) = self else { return nil }
        guard let period else {
            return String(localized: "The country report didn’t download.", comment: "kind:detail · Analytics own traffic error")
        }
        return String(localized: "The country report for \(period.text) didn’t download.", comment: "kind:detail · Analytics own traffic error")
    }

    /// Whether the period's facts can be split by territory.
    static func canSplit(_ dataset: AnalyticsDataset, period: AnalyticsPeriod) -> Bool {
        let facts = dataset.engagement.filter { period.contains($0.day) } + dataset.leftOutEngagement.filter { period.contains($0.day) }
        return facts.isEmpty || facts.contains { !$0.territory.isEmpty }
    }
}
