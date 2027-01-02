//
//  FunnelChartPoint+Make.swift
//  Atlas
//

import Foundation

extension FunnelChartPoint {
    /// `stage` on `day`, from that day's counts: nil when it has no row. A
    /// day nobody saw the app is a zero; one Apple's files miss is a gap.
    static func make(_ day: AnalyticsDay, stage: FunnelStage, totals: FunnelTotals?, isMissing: Bool, isArriving: Bool) -> FunnelChartPoint {
        // Paid per trial is only sales, which Apple sends complete.
        let isSales = stage == .paid
        var point = FunnelChartPoint(day: day, isArriving: isArriving && !isSales)
        if isMissing, !isSales {
            point.gap = .notSent
        } else if stage == .impressions {
            point.value = Double(totals?.impressions ?? 0)
        } else if let value = totals?.fraction(stage) {
            point.value = value
            point.count = totals?.rateCount(stage)
            point.total = totals?.rateTotal(stage)
        } else {
            point.gap = stage == .downloads && totals?.lacksPageDownloads == true ? .notSplit : .nothingBefore
        }
        return point
    }
}
