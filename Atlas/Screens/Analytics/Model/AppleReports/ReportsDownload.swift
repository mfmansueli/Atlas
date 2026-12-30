//
//  ReportsDownload.swift
//  Atlas
//

import Foundation

/// What one check of the newer reports found: the instances read, and,
/// for each report Apple lists for the app, how many instances it has.
struct ReportsDownload: Hashable, Sendable {
    var batches: [ReportBatch] = []
    /// Reports Apple lists, with their instance count (old ones included).
    var listed: [AppleReportKind: Int] = [:]
    /// For a listed report with no daily instance: the weekly and monthly
    /// ones Apple made instead, when there are any.
    var weeklyOrMonthly: [AppleReportKind: Int] = [:]
    /// Why some instances weren't read (Apple's hourly limit): the others
    /// are kept, and these are asked for at the next check.
    var failure: AppleErrorCopy?
}
