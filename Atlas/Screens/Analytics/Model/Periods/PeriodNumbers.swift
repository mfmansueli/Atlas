//
//  PeriodNumbers.swift
//  Atlas
//

import Foundation

/// What Apple's weekly or monthly files say about one week or month.
struct PeriodNumbers: Hashable, Sendable, Codable, Identifiable {
    var granularity: ReportGranularity
    var first: AnalyticsDay
    /// By `EngagementReportKind.rawValue`: the Detailed files' rows by
    /// product page, source, referrer and campaign.
    var pages: [String: [EngagementFact]] = [:]
    /// By `AppleReportKind.rawValue`: the newer reports' totals.
    var reports: [String: [ReportFact]] = [:]
    /// The same reports by product page, referrer and campaign.
    var detailed: [String: [ReportFact]] = [:]
    /// Which file each came from: a later one replaces an earlier one's.
    var processed: [String: Int] = [:]

    var id: String { "\(granularity.rawValue)|\(first.number)" }
    var period: AnalyticsPeriod { granularity.period(from: first) }

    /// "November", "Nov 2–8".
    var name: String {
        switch granularity {
        case .weekly: period.text
        case .monthly: first.date.formatted(Date.FormatStyle(timeZone: .gmt).month(.wide))
        }
    }

    /// Impressions, page views and downloads together, by page, source,
    /// referrer and campaign.
    var pageFacts: [EngagementFact] { EngagementFact.merged(pages.values.flatMap(\.self)) }

    /// The newer reports' Detailed rows, for the columns that split
    /// subscribers by page and campaign.
    var archive: ReportsArchive {
        var archive = ReportsArchive()
        archive.facts = reports.merging(detailed) { $1 }
        archive.detailed = detailed
        return archive
    }

    /// `content` is `batch`'s rows about this week or month.
    mutating func apply(_ content: PeriodBatch.Content, of batch: PeriodBatch) {
        let known = processed[batch.key]
        if let known, known > batch.processing.number { return }
        processed[batch.key] = batch.processing.number
        switch content {
        case let .engagement(kind, facts): pages[kind.rawValue] = facts
        case let .report(kind, isDetailed, facts):
            if isDetailed { detailed[kind.rawValue] = facts } else { reports[kind.rawValue] = facts }
        }
    }
}
