//
//  AnalyticsServices.swift
//  Atlas
//

import Foundation

/// What Analytics needs from App Store Connect. `LiveAnalyticsServices`
/// reads Apple; tests and DEBUG scenes swap in fakes.
@MainActor
protocol AnalyticsServices {
    /// The report requests Apple has for the app.
    func requestStatus(appID: StoreApp.ID) async throws -> AnalyticsRequestStatus
    /// Asks Apple to make the app's reports: an ongoing request, plus a
    /// one-time snapshot of earlier data (another one with
    /// `snapshotAgain`). Returns the requests it made, not those Apple had.
    /// Throws `.forbidden` when the key isn't Admin. With the next two, the
    /// only writes Analytics makes.
    func askForReports(appID: StoreApp.ID, snapshotAgain: Bool) async throws -> [String]
    /// Asks for another one-time snapshot, for days whose files Apple no
    /// longer has. Its id; nil when Apple refuses (it takes one a month).
    func askForSnapshot(appID: StoreApp.ID) async throws -> String?
    /// Removes the app's report requests: only `requestIDs`, or every one
    /// when it's nil.
    func stopReports(appID: StoreApp.ID, requestIDs: [String]?) async throws
    /// Downloads and reads the report instances not in `known`.
    func downloadEngagement(appID: StoreApp.ID, known: Set<String>) async throws -> [EngagementBatch]
    /// Reads Sales and Trends for `days` (events and charges) and
    /// `activeDays` (active subscriptions). Throws `.forbidden` when the
    /// key's role can't read sales.
    func downloadSales(vendorNumber: String, days: [AnalyticsDay], activeDays: [AnalyticsDay]) async throws -> SalesDownload
    /// Lists the newer reports Apple has for the app (Retention Messaging,
    /// subscription events and states, crashes, installs and deletions,
    /// sessions, web preview, widgets) and reads the instances not in
    /// `known`.
    func downloadReports(appID: StoreApp.ID, known: Set<String>) async throws -> ReportsDownload
    /// Reads the weekly and monthly files of `granularities` not in
    /// `known`, the newest first.
    func downloadPeriods(appID: StoreApp.ID, granularities: [ReportGranularity], known: Set<String>) async throws -> PeriodDownload
    /// The app's Billing Grace Period; nil when it has none.
    func gracePeriod(appID: StoreApp.ID) async throws -> GracePeriodSetting?
    /// Turns Billing Grace Period on, after the person confirmed it.
    func turnOnGracePeriod(_ setting: GracePeriodSetting, duration: GracePeriodSetting.Duration) async throws
    /// After a download Apple's limit cut short: waits until Apple takes
    /// requests again. False when the rest is for the next check.
    func outlastWait() async throws -> Bool
    /// A canned context instead of reading the other sections; nil reads
    /// them (the live services).
    var fixedContext: AnalyticsContext? { get }
}

extension AnalyticsServices {
    var fixedContext: AnalyticsContext? { nil }

    func outlastWait() async throws -> Bool { false }

    /// None: fakes that only know the funnel's reports.
    func downloadReports(appID _: StoreApp.ID, known _: Set<String>) async throws -> ReportsDownload { ReportsDownload() }

    /// None: fakes that only know the daily reports.
    func downloadPeriods(appID _: StoreApp.ID, granularities _: [ReportGranularity], known _: Set<String>) async throws -> PeriodDownload {
        PeriodDownload()
    }

    func gracePeriod(appID _: StoreApp.ID) async throws -> GracePeriodSetting? { nil }

    func turnOnGracePeriod(_: GracePeriodSetting, duration _: GracePeriodSetting.Duration) async throws {}
}
