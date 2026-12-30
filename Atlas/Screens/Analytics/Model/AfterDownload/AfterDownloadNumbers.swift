//
//  AfterDownloadNumbers.swift
//  Atlas
//

import Foundation

/// What people do after the download, for one slice (the whole app, a
/// product page, a campaign, a source), from Apple's Installations and
/// Deletions, App Sessions and widget reports. Each counts only people who
/// share analytics with developers: a sample, so rates matter more than
/// counts.
struct AfterDownloadNumbers: Hashable, Sendable {
    /// First-time downloads and redownloads that were installed.
    var installs = 0
    var deletions = 0
    /// Deletions of an app downloaded in the same days as `installs`, within
    /// 30 days of the download (Apple fills App Download Date only then).
    var recentDeletions = 0
    /// Deletions by people who had the app for more than 30 days.
    var olderDeletions = 0
    var sessions = 0
    /// Device-days: each day's active devices, added up, so one device
    /// active all 28 days counts 28 times. Not a count of devices.
    var deviceDays = 0
    var sessionSeconds = 0
    /// Devices that added a widget; only the assistants' tools say it.
    var widgetDevices = 0
    var days = 0

    /// How much wider a test per device-day is than a plain Poisson one:
    /// the same devices come back every day, so the days aren't independent.
    static let deviceDayDispersion = 2.0

    /// Deletions per 1,000 device-days (not per 1,000 devices); nil without
    /// active devices.
    var deletionsPerThousandDeviceDays: Double? {
        deviceDays > 0 ? Double(deletions) * 1000 / Double(deviceDays) : nil
    }

    /// Deleted within 30 days of the download, per install.
    var deletedWithin30: AnalyticsRate {
        AnalyticsStatistics.rate(count: min(recentDeletions, installs), total: installs)
    }

    /// Sessions on a day the app is used. Not "a week": most people don't
    /// open it every day, and the daily files don't say how many days they do.
    var sessionsPerActiveDay: Double? {
        deviceDays > 0 ? Double(sessions) / Double(deviceDays) : nil
    }

    /// Whether either number of the Overview's box can be said.
    var hasRates: Bool { deletedWithin30.measured != nil || sessionsPerActiveDay != nil }

    var isEmpty: Bool { installs == 0 && deletions == 0 && sessions == 0 }

    /// Whether a deleted app was downloaded in `period`: the same people the
    /// installs count. Files read before Atlas kept the date say only that it
    /// was within 30 days ("1").
    private static func isDownloaded(_ value: String, in period: AnalyticsPeriod) -> Bool {
        guard !value.isEmpty else { return false }
        return AnalyticsDay(iso: value).map(period.contains) ?? true
    }

    /// The numbers for `period`, of the rows `matching` lets through.
    static func make(
        _ reports: ReportsArchive, period: AnalyticsPeriod, matching: (ReportRecord) -> Bool = { _ in true }
    ) -> AfterDownloadNumbers {
        var numbers = AfterDownloadNumbers(days: period.length)
        for record in reports.records(.installs).within(period) where matching(record) {
            let event = record.lower(.event)
            if event.hasPrefix("install") {
                let type = record.lower(.downloadType)
                if type.isEmpty || type.contains("first") || type.contains("redownload") { numbers.installs += record.count() }
            } else if event.hasPrefix("delete") {
                numbers.deletions += record.count()
                if record[.recentDownload].isEmpty { numbers.olderDeletions += record.count() }
                if isDownloaded(record[.recentDownload], in: period) { numbers.recentDeletions += record.count() }
            }
        }
        for record in reports.records(.sessions).within(period) where matching(record) {
            numbers.sessions += record.count(.sessions)
            numbers.deviceDays += record.count(.uniqueDevices)
            numbers.sessionSeconds += record.count(.duration)
        }
        for record in reports.records(.widgets).within(period) where matching(record) {
            numbers.widgetDevices += record.count(.uniqueDevices) > 0 ? record.count(.uniqueDevices) : record.count()
        }
        return numbers
    }
}
