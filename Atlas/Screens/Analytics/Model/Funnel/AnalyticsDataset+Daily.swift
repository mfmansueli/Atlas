//
//  AnalyticsDataset+Daily.swift
//  Atlas
//

import Foundation

/// A step's count day by day, for how much it varies by itself.
extension AnalyticsDataset {
    func dailyCounts(_ stage: FunnelStage, in period: AnalyticsPeriod) -> [Int] {
        var counts: [Int: Int] = [:]
        if stage.isSales {
            for event in events where period.contains(event.day) {
                let isCounted = switch event.kind {
                case .trialStart: stage == .trials
                case .paidFromTrial, .paidStart, .paidFromOffer: stage == .paid
                default: false
                }
                if isCounted { counts[event.day.number, default: 0] += event.quantity }
            }
        } else {
            for fact in engagement where period.contains(fact.day) {
                let count = switch stage {
                case .impressions: fact.impressions
                case .pageViews: fact.pageViews
                default: fact.downloads
                }
                counts[fact.day.number, default: 0] += count
            }
        }
        return period.days.map { counts[$0.number] ?? 0 }
    }

    /// How much more than chance the step's days vary around their own
    /// period's average, at least 1. On fewer than a week of days with a
    /// count there's nothing to see it by.
    func dailyDispersion(_ stage: FunnelStage, in periods: [AnalyticsPeriod]) -> Double {
        let daily = periods.map { dailyCounts(stage, in: $0) }
        guard daily.allSatisfy({ days in days.count { $0 > 0 } >= 7 }) else { return 1 }
        return AnalyticsStatistics.dispersion(within: daily)
    }
}
