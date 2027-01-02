//
//  AnalyticsStore.swift
//  Atlas
//

import Foundation
import Observation

/// Analytics' data on this Mac: each app's downloaded facts, the vendor's
/// sales, the settings and the findings' state. Kept as JSON in Application
/// Support when given a directory; in memory otherwise (tests, DEBUG
/// scenes). Everything is computed locally from it; nothing here writes to
/// App Store Connect.
@MainActor
@Observable
final class AnalyticsStore {
    static let shared = AnalyticsStore(directory: sharedDirectory)

    static var defaultDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "Atlas/Analytics")
    }

    private static var sharedDirectory: URL? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return defaultDirectory
    }

    private(set) var settings = AnalyticsSettings()
    private(set) var sales = SalesArchive()
    private(set) var activity: [StoreApp.ID: AnalyticsActivity] = [:]
    /// Apps whose first reports arrived since the person last looked, for
    /// the window's toast.
    private(set) var arrivals: [StoreApp.ID] = []
    /// What went wrong reading sales that isn't the key's role, e.g. a
    /// vendor number Apple doesn't know.
    private(set) var salesError: String?
    /// Sales and Trends was asked for since launch. A Mac that never read a
    /// day of sales asks again at the next launch, not the next day.
    var askedForSalesThisLaunch = false
    /// False with the person's own key: Apple keeps sales for team keys, so
    /// they aren't asked for.
    var keyMayReadSales = true
    /// What went wrong reading the newer reports; the funnel still shows.
    var reportsError: String?

    /// Why each app's last check failed, in Atlas's words with Apple's
    /// apart, for the notice's Show Details (board 95).
    private(set) var refreshFailures: [StoreApp.ID: AppleErrorCopy] = [:]

    /// The app's Billing Grace Period, read with the reports; nil until read.
    private(set) var gracePeriods: [StoreApp.ID: GracePeriodSetting] = [:]

    private var archives: [StoreApp.ID: EngagementArchive] = [:]
    private var reportArchives: [StoreApp.ID: ReportsArchive] = [:]
    private var periodArchives: [StoreApp.ID: PeriodArchive] = [:]
    @ObservationIgnored private let directory: URL?
    @ObservationIgnored var now: () -> Date = { .now }
    /// The versions people have (`StoreVersionStore`), so nothing compares
    /// the next one before it's out.
    @ObservationIgnored var releasedVersions: (StoreApp.ID) -> ReleasedVersions = { _ in ReleasedVersions() }

    init(directory: URL? = nil) {
        self.directory = directory
        guard let directory else { return }
        settings = Self.read(AnalyticsSettings.self, at: directory.appending(path: "settings.json")) ?? AnalyticsSettings()
        sales = Self.read(SalesArchive.self, at: directory.appending(path: "sales.json")) ?? SalesArchive()
        sales.rereadForNewerReader()
    }

    // MARK: - Reading

    func record(for appID: StoreApp.ID) -> AnalyticsAppRecord {
        settings.records[appID] ?? AnalyticsAppRecord()
    }

    func archive(for appID: StoreApp.ID) -> EngagementArchive {
        if let archive = archives[appID] { return archive }
        var archive = directory.flatMap { Self.read(EngagementArchive.self, at: $0.appending(path: "engagement-\(appID).json")) } ?? EngagementArchive()
        // Saved by an Atlas that read less of each file (no Get taps, no
        // event pages): the next refresh reads Apple's files again.
        _ = archive.rereadForNewerReader()
        archives[appID] = archive
        return archive
    }

    /// The newer reports (retention, subscribers by page, crashes…), with
    /// which versions people have.
    func reports(for appID: StoreApp.ID) -> ReportsArchive {
        var archive = keptReports(for: appID)
        archive.released = releasedVersions(appID)
        return archive
    }

    private func keptReports(for appID: StoreApp.ID) -> ReportsArchive {
        if let archive = reportArchives[appID] { return archive }
        var archive = directory.flatMap { Self.read(ReportsArchive.self, at: $0.appending(path: "reports-\(appID).json")) } ?? ReportsArchive()
        // Saved by an Atlas that counted from the Detailed files.
        archive.rereadForNewerReader()
        reportArchives[appID] = archive
        return archive
    }

    /// Apple's weekly and monthly files.
    func periods(for appID: StoreApp.ID) -> PeriodArchive {
        if let archive = periodArchives[appID] { return archive }
        let archive = directory.flatMap { Self.read(PeriodArchive.self, at: $0.appending(path: "periods-\(appID).json")) } ?? PeriodArchive()
        periodArchives[appID] = archive
        return archive
    }

    func setup(for appID: StoreApp.ID) -> AnalyticsSetup {
        let record = record(for: appID)
        if record.keyCannotAsk { return .keyCannotAsk }
        guard let asked = record.askedOn else { return .off }
        let hasSales = sales.events.contains { $0.appID == appID }
        return archive(for: appID).isEmpty && !hasSales && reports(for: appID).isEmpty ? .waiting(asked: asked) : .ready
    }

    var salesState: SalesState {
        // An own key: a vendor number wouldn't help.
        guard keyMayReadSales else { return .keyCannotRead }
        if settings.vendorNumber.isEmpty { return .needsVendorNumber }
        if settings.keyCannotReadSales { return .keyCannotRead }
        return sales.days.isEmpty ? .waiting : .ready
    }

    /// Everything known about `app`, for the views to compute from, without
    /// the territories the person left out (board 96).
    func dataset(for app: StoreApp, sellsSubscriptions: Bool) -> AnalyticsDataset {
        fullDataset(for: app, sellsSubscriptions: sellsSubscriptions).leavingOut(Set(traffic(for: app.id).leftOut))
    }

    /// Everything known about `app`, left-out territories included.
    func fullDataset(for app: StoreApp, sellsSubscriptions: Bool) -> AnalyticsDataset {
        let archive = archive(for: app.id)
        return AnalyticsDataset(
            appID: app.id,
            appName: app.name,
            engagement: archive.facts,
            pages: archive.pageFacts,
            daysWithoutInputs: archive.daysWithoutInputs,
            events: sales.events.filter { $0.appID == app.id },
            subscribers: sales.subscribers.filter { $0.appID == app.id },
            active: sales.active.filter { $0.appID == app.id },
            salesDays: Set(sales.days.map(AnalyticsDay.init(number:))),
            reports: reports(for: app.id),
            periods: periods(for: app.id),
            gracePeriod: gracePeriods[app.id],
            engagementState: archive.isEmpty ? .waiting(asked: record(for: app.id).askedOn) : .ready,
            salesState: salesState,
            sellsSubscriptions: sellsSubscriptions
        )
    }

    func activity(for appID: StoreApp.ID) -> AnalyticsActivity {
        activity[appID] ?? .idle
    }

    func findings(for appID: StoreApp.ID) -> AnalyticsFindingsState {
        settings.findings[appID] ?? AnalyticsFindingsState()
    }

    /// What the person answered to "Is this you?" for the app.
    func traffic(for appID: StoreApp.ID) -> TrafficChoices {
        settings.traffic?[appID] ?? TrafficChoices()
    }

    func updateTraffic(_ change: (inout TrafficChoices) -> Void, for appID: StoreApp.ID) {
        var choices = traffic(for: appID)
        change(&choices)
        guard choices != traffic(for: appID) else { return }
        var all = settings.traffic ?? [:]
        all[appID] = choices.isEmpty ? nil : choices
        settings.traffic = all.isEmpty ? nil : all
        save()
    }

    /// New findings to read, for the section's gray count.
    func newFindingCount(for appID: StoreApp.ID) -> Int {
        guard setup(for: appID) == .ready else { return 0 }
        return findings(for: appID).newCount
    }

    // MARK: - Settings

    func setVendorNumber(_ number: String) {
        let trimmed = number.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed != settings.vendorNumber else { return }
        settings.vendorNumber = trimmed
        // Another vendor's sales aren't this one's.
        settings.keyCannotReadSales = false
        settings.salesReadAgainAt = nil
        salesError = nil
        sales = SalesArchive()
        save()
        saveSales()
    }

    func setRefreshMode(_ mode: AnalyticsRefreshMode) {
        settings.refreshMode = mode
        save()
    }

    // MARK: - Findings

    func updateFindings(_ change: (inout AnalyticsFindingsState) -> Void, for appID: StoreApp.ID) {
        var state = findings(for: appID)
        change(&state)
        guard state != settings.findings[appID] else { return }
        settings.findings[appID] = state
        save()
    }

    /// An assistant's finding, from `add_finding`; one with the same id
    /// replaces the earlier one.
    func add(_ finding: AnalyticsFinding, for appID: StoreApp.ID) {
        updateFindings({ state in
            state.fromAssistants.removeAll { $0.id == finding.id }
            state.fromAssistants.insert(finding, at: 0)
            state.dismissed.removeAll { $0.id == finding.id }
            state.seen.remove(finding.id)
        }, for: appID)
    }

    func dismiss(_ finding: AnalyticsFinding, for appID: StoreApp.ID) {
        updateFindings({ state in
            state.dismissed.removeAll { $0.id == finding.id }
            state.dismissed.insert(DismissedFinding(finding: finding, date: now()), at: 0)
        }, for: appID)
    }

    func restore(_ id: AnalyticsFinding.ID, for appID: StoreApp.ID) {
        updateFindings({ $0.dismissed.removeAll { $0.id == id } }, for: appID)
    }

    func markFindingsSeen(for appID: StoreApp.ID) {
        updateFindings({ state in state.seen.formUnion(state.open.map(\.id)) }, for: appID)
    }

    func consumeArrivals() -> [StoreApp.ID] {
        defer { arrivals = [] }
        return arrivals
    }

    // MARK: - Changing (used by the refresh)

    func update(_ appID: StoreApp.ID, _ change: (inout AnalyticsAppRecord) -> Void) {
        var record = record(for: appID)
        change(&record)
        settings.records[appID] = record
        save()
    }

    func setActivity(_ value: AnalyticsActivity, for appID: StoreApp.ID) {
        activity[appID] = value
        if case .failed = value { return }
        refreshFailures[appID] = nil
    }

    /// The check failed with `copy`: the activity, and Apple's words kept
    /// apart for Show Details.
    func setFailure(_ copy: AppleErrorCopy, for appID: StoreApp.ID) {
        activity[appID] = .failed(copy.text)
        refreshFailures[appID] = copy
    }

    func refreshFailure(for appID: StoreApp.ID) -> AppleErrorCopy? {
        refreshFailures[appID]
    }

    func apply(_ batches: [EngagementBatch], to appID: StoreApp.ID) {
        guard !batches.isEmpty else { return }
        var archive = archive(for: appID)
        let wasEmpty = archive.isEmpty
        archive.apply(batches)
        archives[appID] = archive
        if let directory { Self.write(archive, to: directory.appending(path: "engagement-\(appID).json")) }
        if wasEmpty, !archive.isEmpty, !record(for: appID).announcedArrival {
            update(appID) { $0.announcedArrival = true }
            arrivals.append(appID)
        }
    }

    func apply(_ download: ReportsDownload, to appID: StoreApp.ID) {
        var archive = keptReports(for: appID)
        archive.apply(download, now: now())
        guard archive != reportArchives[appID] else { return }
        reportArchives[appID] = archive
        if let directory { Self.write(archive, to: directory.appending(path: "reports-\(appID).json")) }
    }

    func apply(_ download: PeriodDownload, looking granularities: [ReportGranularity], to appID: StoreApp.ID) {
        var archive = periods(for: appID)
        archive.apply(download, looking: granularities, now: now())
        periodArchives[appID] = archive
        if let directory { Self.write(archive, to: directory.appending(path: "periods-\(appID).json")) }
    }

    func setGracePeriod(_ setting: GracePeriodSetting?, for appID: StoreApp.ID) {
        gracePeriods[appID] = setting
    }

    func apply(_ download: SalesDownload) {
        sales.apply(download, today: .pacific(now()))
        saveSales()
        settings.salesLastRead = now()
        // A day Apple refuses is asked for again with the next day's.
        settings.salesReadAgainAt = download.isRateLimited ? now().addingTimeInterval(Self.salesRetryDelay) : nil
        save()
    }

    /// Nothing of the read arrived: it's due again in a while, also when
    /// nothing was ever read.
    func readSalesAgainLater() {
        settings.salesReadAgainAt = now().addingTimeInterval(Self.salesRetryDelay)
        save()
    }

    func setSalesProblem(keyCannotRead: Bool, error: String?) {
        salesError = error
        guard settings.keyCannotReadSales != keyCannotRead else { return }
        settings.keyCannotReadSales = keyCannotRead
        save()
    }

    /// Forgets what was asked for `appID`; what's downloaded stays.
    /// `stoppedReading` is the person's Stop: a request still at Apple isn't
    /// read again until they ask.
    func turnOff(_ appID: StoreApp.ID, stoppedReading: Bool = false) {
        update(appID) { record in
            record.askedOn = nil
            record.announcedArrival = false
            record.madeRequestIDs = nil
            record.wantsSnapshot = nil
            record.stoppedReading = stoppedReading ? true : nil
        }
    }

    /// The Sample App, DEBUG scenes and tests: an app's whole state at once.
    func load(
        appID: StoreApp.ID, record: AnalyticsAppRecord, archive: EngagementArchive = EngagementArchive(),
        findings: AnalyticsFindingsState = AnalyticsFindingsState(), reports: ReportsArchive = ReportsArchive(),
        gracePeriod: GracePeriodSetting? = nil, periods: PeriodArchive = PeriodArchive()
    ) {
        settings.records[appID] = record
        settings.findings[appID] = findings
        archives[appID] = archive
        reportArchives[appID] = reports
        periodArchives[appID] = periods
        gracePeriods[appID] = gracePeriod
    }

    func load(sales: SalesArchive, vendorNumber: String, keyCannotReadSales: Bool = false) {
        self.sales = sales
        settings.vendorNumber = vendorNumber
        settings.keyCannotReadSales = keyCannotReadSales
    }

    // MARK: - Files

    private func save() {
        guard let directory else { return }
        Self.write(settings, to: directory.appending(path: "settings.json"))
    }

    private func saveSales() {
        guard let directory else { return }
        Self.write(sales, to: directory.appending(path: "sales.json"))
    }

    private static func read<Value: Decodable>(_ type: Value.Type, at url: URL) -> Value? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(type, from: data)
    }

    private static func write(_ value: some Encodable, to url: URL) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? encoder.encode(value).write(to: url, options: .atomic)
    }
}
