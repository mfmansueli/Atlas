//
//  ReportBatch.swift
//  Atlas
//

import Foundation

/// One downloaded instance of a newer report, read.
struct ReportBatch: Hashable, Sendable {
    var instanceID: String
    var kind: AppleReportKind
    /// The Detailed file: it names the product page, referrer and campaign,
    /// and leaves out every row under 5 people. False for a report Apple
    /// makes in one variant only.
    var isDetailed = false
    var processing: AnalyticsDay
    var facts: [ReportFact]
}
