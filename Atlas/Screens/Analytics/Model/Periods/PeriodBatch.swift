//
//  PeriodBatch.swift
//  Atlas
//

import Foundation

/// One weekly or monthly file, read. Its rows are dated with their week's
/// or month's first day, and one file can hold several of them.
struct PeriodBatch: Hashable, Sendable {
    enum Content: Hashable, Sendable {
        /// A funnel report's Detailed file, by page, source, referrer and campaign.
        case engagement(EngagementReportKind, [EngagementFact])
        case report(AppleReportKind, isDetailed: Bool, [ReportFact])
    }

    var instanceID: String
    var granularity: ReportGranularity
    var processing: AnalyticsDay
    var content: Content

    /// Its rows, each week or month on its own.
    var byPeriod: [AnalyticsDay: Content] {
        switch content {
        case let .engagement(kind, facts):
            Dictionary(grouping: facts) { granularity.firstDay(of: $0.day) }.mapValues { .engagement(kind, $0) }
        case let .report(kind, isDetailed, facts):
            Dictionary(grouping: facts) { granularity.firstDay(of: $0.day) }.mapValues { .report(kind, isDetailed: isDetailed, $0) }
        }
    }

    /// Which file of the week or month this is.
    var key: String {
        switch content {
        case let .engagement(kind, _): "engagement|\(kind.rawValue)"
        case let .report(kind, isDetailed, _): "report|\(kind.rawValue)|\(isDetailed)"
        }
    }
}
