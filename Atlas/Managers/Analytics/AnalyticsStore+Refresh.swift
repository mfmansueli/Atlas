//
//  AnalyticsStore+Refresh.swift
//  Atlas
//

import Foundation

/// Asking Apple, stopping, and the download every view starts from.
extension AnalyticsStore {
    /// Days of sales read the first time: 90 days against the 90 before.
    static let salesHistoryDays = 180
    /// The newest days are read again each time: Apple fills them in late.
    static let salesRereadDays = 3
    /// Older than this, the data is "older than expected".
    static let staleAfterDays = 4
    /// Apple deletes a report's files after this many days; a one-time
    /// snapshot has the days before.
    static let filesKeptDays = 35
    /// Sales and Trends has the day before by 8 in the morning, Pacific time.
    static let salesReadyHour = 8
    /// The days of sales left when Apple's hourly limit was reached, or a
    /// read that didn't arrive at all, are asked for again at the first
    /// check after this long: Apple's hour is rolling, so a few minutes
    /// give some of the quota back.
    static let salesRetryDelay: TimeInterval = 15 * 60

    /// "Ask Apple for Reports". A refusal for the key's role is remembered
    /// and shown as its own state, not as an error.
    func ask(for appID: StoreApp.ID, services: any AnalyticsServices) async {
        setActivity(.loading(finished: 0), for: appID)
        do {
            let snapshotAgain = hasLostDays(appID) || record(for: appID).wantsSnapshot == true
            let made = try await services.askForReports(appID: appID, snapshotAgain: snapshotAgain)
            update(appID) { record in
                // Asked before Atlas kept its requests: still unknown.
                let isUnknown = record.askedOn != nil && record.madeRequestIDs == nil
                record.madeRequestIDs = isUnknown ? nil : (record.madeRequestIDs ?? []) + made
                record.askedOn = now()
                record.keyCannotAsk = false
                record.stoppedReading = nil
            }
            setActivity(.idle, for: appID)
        } catch let error as AppStoreConnectError where error.isRoleRefusal {
            update(appID) { $0.keyCannotAsk = true }
            setActivity(.idle, for: appID)
        } catch {
            let copy = AppleErrorCopy(String(localized: "Apple wasn’t asked for reports.", comment: "kind:error"), error: error)
            setActivity(.failed(copy.text), for: appID)
        }
    }

    /// "Stop Asking Apple for Reports": removes the requests Atlas made, and
    /// leaves the ones other tools read. When Atlas asked before it kept
    /// its requests it can't tell them apart, and the confirmation says it
    /// removes them all.
    func stop(for appID: StoreApp.ID, services: any AnalyticsServices) async -> String? {
        let made = record(for: appID).madeRequestIDs
        do {
            if made?.isEmpty != true { try await services.stopReports(appID: appID, requestIDs: made) }
            turnOff(appID, stoppedReading: true)
            return nil
        } catch {
            return AppleErrorCopy(String(localized: "Reports weren’t stopped.", comment: "kind:error"), error: error).text
        }
    }

    /// Checks what Apple has and downloads what's new: the app's report
    /// instances, then the vendor's sales.
    func refresh(_ appID: StoreApp.ID, services: any AnalyticsServices) async {
        guard !activity(for: appID).isLoading else { return }
        setActivity(.loading(finished: 0), for: appID)
        do {
            let status = try await services.requestStatus(appID: appID)
            if status.isOn, record(for: appID).stoppedReading != true {
                // A request made elsewhere (or on another Mac) counts as
                // asked, and isn't Atlas's to remove.
                if record(for: appID).askedOn == nil {
                    update(appID) { record in
                        record.askedOn = now()
                        record.madeRequestIDs = []
                    }
                }
                update(appID) { $0.keyCannotAsk = false }
                await askForLostDays(appID, services: services)
                let batches = try await services.downloadEngagement(appID: appID, known: archive(for: appID).instanceIDs)
                apply(batches, to: appID)
                // The newer reports come with the same request. One that
                // fails doesn't keep the funnel from showing.
                do {
                    var download = try await services.downloadReports(appID: appID, known: reports(for: appID).instanceIDs)
                    apply(download, to: appID)
                    // Cut short by Apple's limit: what came is kept, and the
                    // rest follows by itself after the wait.
                    while download.failure != nil, try await services.outlastWait() {
                        download = try await services.downloadReports(appID: appID, known: reports(for: appID).instanceIDs)
                        apply(download, to: appID)
                    }
                    reportsError = download.failure?.text
                    try await refreshPeriods(appID, services: services)
                } catch is CancellationError {
                    throw CancellationError()
                } catch {
                    reportsError = AppleErrorCopy(String(localized: "Some reports didn’t load.", comment: "kind:error"), error: error).text
                }
                if let setting = try? await services.gracePeriod(appID: appID) { setGracePeriod(setting, for: appID) }
            } else if record(for: appID).askedOn != nil {
                // Apple stops requests nobody reads for a long time.
                turnOff(appID)
            }
            setActivity(.loading(finished: 1), for: appID)
            await refreshSales(services: services)
            update(appID) { $0.lastChecked = now() }
            setActivity(.idle, for: appID)
        } catch {
            let copy = AppleErrorCopy(String(localized: "Analytics didn’t load.", comment: "kind:error"), error: error)
            setFailure(copy, for: appID)
        }
    }

    /// Reads the weekly and monthly files once they're due: they're ready
    /// on a Friday and on the 5th, and listing them isn't cheap.
    private func refreshPeriods(_ appID: StoreApp.ID, services: any AnalyticsServices) async throws {
        let kept = periods(for: appID)
        let due = kept.due(at: now())
        guard !due.isEmpty else { return }
        let download = try await services.downloadPeriods(appID: appID, granularities: due, known: kept.instanceIDs)
        apply(download, looking: due, to: appID)
        if let failure = download.failure { reportsError = failure.text }
    }

    /// Whether days between the newest one kept and today are gone from
    /// Apple's daily files (Atlas wasn't opened for over 35 days).
    private func hasLostDays(_ appID: StoreApp.ID) -> Bool {
        let reports = reports(for: appID)
        let newest = (AppleReportKind.allCases.map { reports.lastDay($0) } + [archive(for: appID).lastDay]).compactMap(\.self).max()
        guard let newest else { return false }
        return AnalyticsDay(now()).number - newest.number > Self.filesKeptDays
    }

    /// Asks for another one-time snapshot when days are missing that Apple's
    /// daily files no longer have, or whose totals still leave people out.
    /// Apple takes one a month: refused, it's asked again at each check.
    /// Never for a request Atlas didn't make.
    private func askForLostDays(_ appID: StoreApp.ID, services: any AnalyticsServices) async {
        let known = record(for: appID)
        guard known.madeRequestIDs?.isEmpty != true else { return }
        let hasOlderTotals = reports(for: appID).detailedTotals != nil && known.snapshotAskedOn == nil
        if hasLostDays(appID) || hasOlderTotals { update(appID) { $0.wantsSnapshot = true } }
        guard record(for: appID).wantsSnapshot == true, let id = try? await services.askForSnapshot(appID: appID) else { return }
        update(appID) { record in
            record.wantsSnapshot = nil
            record.snapshotAskedOn = now()
            record.madeRequestIDs?.append(id)
        }
    }

    /// "Turn On Billing Grace Period…", once the person confirmed it.
    func turnOnGracePeriod(for appID: StoreApp.ID, duration: GracePeriodSetting.Duration, services: any AnalyticsServices) async throws {
        let setting: GracePeriodSetting? = if let known = gracePeriods[appID] { known } else { try await services.gracePeriod(appID: appID) }
        guard let setting else { throw AnalyticsActionError.noGracePeriodSetting }
        try await services.turnOnGracePeriod(setting, duration: duration)
        setGracePeriod(GracePeriodSetting(id: setting.id, isOn: true, duration: duration), for: appID)
    }

    /// Reads the days of Sales and Trends this Mac doesn't have yet. Its
    /// days are Pacific: "yesterday" is Los Angeles's.
    func refreshSales(services: any AnalyticsServices) async {
        let vendorNumber = settings.vendorNumber
        guard !vendorNumber.isEmpty, keyMayReadSales else { return }
        askedForSalesThisLaunch = true
        let yesterday = AnalyticsDay.pacific(now()).adding(-1)
        let reread = Set((0..<Self.salesRereadDays).map { yesterday.adding(-$0).number })
        let days = (0..<Self.salesHistoryDays)
            .map { yesterday.adding(-$0) }
            .filter { reread.contains($0.number) || sales.needsReading($0) }
        // Active subscriptions now (the day before when yesterday's report
        // isn't there yet), and a period earlier for each period.
        let activeDays = [0, 1, 7, 28, 90].map { yesterday.adding(-$0) }.filter { $0 == yesterday || !sales.activeDays.contains($0.number) }
        do {
            let download = try await services.downloadSales(vendorNumber: vendorNumber, days: days, activeDays: activeDays)
            apply(download)
            // The days left follow by themselves after the wait.
            if download.isRateLimited, try await services.outlastWait() { return await refreshSales(services: services) }
            setSalesProblem(keyCannotRead: false, error: Self.salesProblem(in: download))
        } catch let error as AppStoreConnectError where error.isRoleRefusal {
            setSalesProblem(keyCannotRead: true, error: nil)
        } catch let error as SalesVendorNumberError {
            setSalesProblem(keyCannotRead: settings.keyCannotReadSales, error: error.localizedDescription)
        } catch {
            let copy = AppleErrorCopy(String(localized: "Sales didn’t load.", comment: "kind:error"), error: error)
            readSalesAgainLater()
            setSalesProblem(keyCannotRead: settings.keyCannotReadSales, error: copy.text)
        }
    }

    /// "Sales for 12 days didn’t load…" with Apple's words in Details, when
    /// some days failed; the days that loaded are already kept.
    static func salesProblem(in download: SalesDownload) -> String? {
        let count = download.failedDays.count
        guard count > 0 else { return nil }
        let what = count == 1
            ? String(localized: "Sales for one day didn’t load. Atlas asks again at the next check.", comment: "kind:error")
            : String(localized: "Sales for \(count) days didn’t load. Atlas asks again at the next check.", comment: "kind:error")
        return AppleErrorCopy(summary: what, details: download.failure?.details).text
    }

    /// A vendor number with not one day of sales read, not asked for yet
    /// since launch: a failed first read shouldn't wait a whole day.
    var hasNeverReadSales: Bool {
        keyMayReadSales && !settings.vendorNumber.isEmpty && sales.days.isEmpty && !settings.keyCannotReadSales && !askedForSalesThisLaunch
    }

    /// Whether Sales and Trends should have a day it didn't have when it
    /// was last read, or the last read left days out. Its days end at
    /// midnight Pacific, not when the app's reports are checked.
    var isSalesDue: Bool {
        guard !settings.vendorNumber.isEmpty, !settings.keyCannotReadSales else { return false }
        if let again = settings.salesReadAgainAt, now() >= again { return true }
        guard let last = settings.salesLastRead else { return !askedForSalesThisLaunch }
        return Self.newestSalesDay(at: last) < Self.newestSalesDay(at: now())
    }

    /// The newest day Sales and Trends should have a report for at `date`.
    static func newestSalesDay(at date: Date) -> AnalyticsDay {
        AnalyticsDay.pacific(date.addingTimeInterval(-Double(salesReadyHour) * 3600)).adding(-1)
    }

    /// Whether `appID`'s reports should be checked now: never checked, or
    /// not yet today.
    func isDue(_ appID: StoreApp.ID) -> Bool {
        guard record(for: appID).askedOn != nil else { return false }
        if hasNeverReadSales { return true }
        guard let last = record(for: appID).lastChecked else { return true }
        return AnalyticsDay(last) < AnalyticsDay(now())
    }

    /// How many days behind today the newest data is, when that's more
    /// than Apple's usual 1 to 2.
    func staleDays(through: AnalyticsDay?) -> Int? {
        guard let through else { return nil }
        let behind = AnalyticsDay(now()).number - through.number
        return behind >= Self.staleAfterDays ? behind : nil
    }
}
