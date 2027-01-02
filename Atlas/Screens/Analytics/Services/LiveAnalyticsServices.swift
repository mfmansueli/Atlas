//
//  LiveAnalyticsServices.swift
//  Atlas
//

import Foundation

/// Analytics against App Store Connect: the Analytics Reports API for the
/// store page, Sales and Trends for subscriptions.
struct LiveAnalyticsServices: AnalyticsServices {
    let client: AppStoreConnectClient

    /// Reports read at once; Apple allows about 3,600 requests an hour.
    private static let width = 6

    func requestStatus(appID: StoreApp.ID) async throws -> AnalyticsRequestStatus {
        let requests = try await client.analyticsReportRequests(appID: appID)
        let live = requests.filter { $0.attributes.stoppedDueToInactivity != true }
        return AnalyticsRequestStatus(
            requestIDs: live.map(\.id),
            hasOngoing: live.contains { $0.attributes.accessType == "ONGOING" }
        )
    }

    func askForReports(appID: StoreApp.ID, snapshotAgain: Bool) async throws -> [String] {
        var made: [String] = []
        let existing = try await client.analyticsReportRequests(appID: appID).filter { $0.attributes.stoppedDueToInactivity != true }
        let isOn = existing.contains { $0.attributes.accessType == "ONGOING" }
        if !isOn, let id = try await client.createAnalyticsReportRequest(appID: appID, accessType: "ONGOING") { made.append(id) }
        // Earlier data, so periods can be compared as soon as the first
        // report lands. An older snapshot's files are gone after 35 days.
        let hasSnapshot = existing.contains { $0.attributes.accessType == "ONE_TIME_SNAPSHOT" }
        if !hasSnapshot || snapshotAgain, let id = try await askForSnapshot(appID: appID) { made.append(id) }
        return made
    }

    /// Apple takes one a month: a refusal isn't a failure.
    func askForSnapshot(appID: StoreApp.ID) async throws -> String? {
        do {
            return try await client.createAnalyticsReportRequest(appID: appID, accessType: "ONE_TIME_SNAPSHOT")
        } catch AppStoreConnectError.rejected {
            return nil
        }
    }

    func stopReports(appID: StoreApp.ID, requestIDs: [String]?) async throws {
        for request in try await client.analyticsReportRequests(appID: appID) where requestIDs?.contains(request.id) ?? true {
            try await client.deleteAnalyticsReportRequest(id: request.id)
        }
    }

    func downloadEngagement(appID: StoreApp.ID, known: Set<String>) async throws -> [EngagementBatch] {
        let client = client
        let requests = try await client.analyticsReportRequests(appID: appID).filter { $0.attributes.stoppedDueToInactivity != true }
        var pending: [PendingInstance] = []
        for request in requests {
            for kind in EngagementReportKind.allCases {
                let reports = try await client.analyticsReports(requestID: request.id, category: kind.category)
                for report in reports {
                    guard let name = report.attributes.name, kind.matches(reportName: name) else { continue }
                    let isDetailed = name.lowercased().contains("detailed")
                    for instance in try await client.analyticsReportInstances(reportID: report.id) where !known.contains(instance.id) {
                        guard let processing = instance.attributes.processingDate.flatMap(AnalyticsDay.init(iso:)) else { continue }
                        pending.append(PendingInstance(id: instance.id, kind: kind, isDetailed: isDetailed, processing: processing))
                    }
                }
            }
        }
        return try await withThrowingTaskGroup(of: EngagementBatch.self) { group in
            var batches: [EngagementBatch] = []
            var iterator = pending.makeIterator()
            var running = 0
            while running < Self.width, let instance = iterator.next() {
                group.addTask { try await Self.read(instance, appID: appID, client: client) }
                running += 1
            }
            while let batch = try await group.next() {
                batches.append(batch)
                if let instance = iterator.next() {
                    group.addTask { try await Self.read(instance, appID: appID, client: client) }
                }
            }
            return batches
        }
    }

    func downloadSales(vendorNumber: String, days: [AnalyticsDay], activeDays: [AnalyticsDay]) async throws -> SalesDownload {
        let client = client
        try await Self.checkVendorNumber(vendorNumber, before: days + activeDays, client: client)
        let jobs = days.map { SalesJob(day: $0, isActive: false) } + activeDays.map { SalesJob(day: $0, isActive: true) }
        return try await withThrowingTaskGroup(of: SalesDownload.self) { group in
            var result = SalesDownload()
            var iterator = jobs.makeIterator()
            var running = 0
            while running < Self.width, let job = iterator.next() {
                group.addTask { try await Self.readKeepingFailure(job, vendorNumber: vendorNumber, client: client) }
                running += 1
            }
            while let part = try await group.next() {
                result.days += part.days
                result.events += part.events
                result.subscribers += part.subscribers
                result.activeDays += part.activeDays
                result.active += part.active
                result.missingDays += part.missingDays
                result.missingActiveDays += part.missingActiveDays
                result.failedDays += part.failedDays
                result.failure = result.failure ?? part.failure
                // Every request after the hourly limit is refused too: the
                // days left are asked for after the wait, or at the next
                // check.
                if !part.isRateLimited, !result.isRateLimited, let job = iterator.next() {
                    group.addTask { try await Self.readKeepingFailure(job, vendorNumber: vendorNumber, client: client) }
                } else if part.isRateLimited {
                    result.isRateLimited = true
                }
            }
            while let job = iterator.next() {
                if !job.isActive { result.failedDays.append(job.day) }
            }
            return result
        }
    }

    func downloadReports(appID: StoreApp.ID, known: Set<String>) async throws -> ReportsDownload {
        let client = client
        let requests = try await client.analyticsReportRequests(appID: appID).filter { $0.attributes.stoppedDueToInactivity != true }
        var listed: [AppleReportKind: Int] = [:]
        var withoutDaily: [AppleReportKind: [String]] = [:]
        var pending: [PendingReport] = []
        for request in requests {
            let reports = try await client.analyticsReports(requestID: request.id, category: nil)
            let matched = reports.compactMap { report -> (id: String, kind: AppleReportKind, isDetailed: Bool)? in
                guard let name = report.attributes.name, let kind = AppleReportKind.kind(reportName: name) else { return nil }
                return (report.id, kind, name.lowercased().contains("detailed"))
            }
            for kind in AppleReportKind.allCases {
                let variants = matched.filter { $0.kind == kind }
                guard !variants.isEmpty else { continue }
                // Totals come from the Standard file, the split by page,
                // referrer and campaign from the Detailed one. A report in
                // one variant only is its own total.
                let hasBoth = variants.contains(where: \.isDetailed) && variants.contains { !$0.isDetailed }
                var instanceCount = 0
                for variant in variants {
                    let instances = try await client.analyticsReportInstances(reportID: variant.id)
                    instanceCount = max(instanceCount, instances.count)
                    for instance in instances where !known.contains(instance.id) {
                        guard let processing = instance.attributes.processingDate.flatMap(AnalyticsDay.init(iso:)) else { continue }
                        pending.append(PendingReport(id: instance.id, kind: kind, isDetailed: variant.isDetailed && hasBoth, processing: processing))
                    }
                }
                listed[kind, default: 0] += instanceCount
                if instanceCount == 0 { withoutDaily[kind, default: []] += variants.map(\.id) }
            }
        }
        // The newest first: they're what's kept if Apple's hourly limit
        // stops the read half way.
        pending.sort { $0.processing > $1.processing }
        let weeklyOrMonthly = try await Self.weeklyOrMonthly(withoutDaily.filter { listed[$0.key] == 0 }, client: client)
        var download = ReportsDownload(listed: listed, weeklyOrMonthly: weeklyOrMonthly)
        try await Self.read(pending, into: &download, appID: appID, client: client)
        return download
    }

    /// Reads `pending` a few at a time, up to Apple's hourly limit.
    private static func read(_ pending: [PendingReport], into download: inout ReportsDownload, appID: String, client: AppStoreConnectClient) async throws {
        let (batches, isLimited) = try await withThrowingTaskGroup(of: ReportBatch?.self) { group in
            var batches: [ReportBatch] = []
            var isLimited = false
            var iterator = pending.makeIterator()
            var running = 0
            while running < width, let instance = iterator.next() {
                group.addTask { try await readUnlessLimited(instance, appID: appID, client: client) }
                running += 1
            }
            while let result = try await group.next() {
                guard let batch = result else {
                    isLimited = true
                    continue
                }
                batches.append(batch)
                if !isLimited, let instance = iterator.next() {
                    group.addTask { try await readUnlessLimited(instance, appID: appID, client: client) }
                }
            }
            return (batches, isLimited)
        }
        download.batches += batches
        guard isLimited else { return }
        download.failure = AppleErrorCopy(String(localized: "Some reports didn’t load.", comment: "kind:error"), error: AppStoreConnectError.rateLimited)
    }

    func downloadPeriods(appID: StoreApp.ID, granularities: [ReportGranularity], known: Set<String>) async throws -> PeriodDownload {
        try await LivePeriodReports(client: client).download(appID: appID, granularities: granularities, known: known)
    }

    /// nil when Apple's hourly limit was reached: what was read is kept,
    /// and this instance is asked for after the wait (`outlastWait()`) or
    /// at the next check.
    private static func readUnlessLimited(_ instance: PendingReport, appID: String, client: AppStoreConnectClient) async throws -> ReportBatch? {
        do {
            return try await read(instance, appID: appID, client: client.failingAtOnce)
        } catch AppStoreConnectError.rateLimited {
            return nil
        }
    }

    /// Apple makes an instance only for a period with enough data, so a
    /// report with no daily one may still have a week's or a month's.
    /// Counted, not read, so Reports from Apple can say so.
    private static func weeklyOrMonthly(
        _ reportIDs: [AppleReportKind: [String]], client: AppStoreConnectClient
    ) async throws -> [AppleReportKind: Int] {
        var counts: [AppleReportKind: Int] = [:]
        for (kind, ids) in reportIDs.sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            var count = 0
            for id in ids where count == 0 {
                for granularity in ["WEEKLY", "MONTHLY"] {
                    count += try await client.analyticsReportInstances(reportID: id, granularity: granularity).count
                }
            }
            if count > 0 { counts[kind] = count }
        }
        return counts
    }

    func outlastWait() async throws -> Bool {
        try await client.outlastWait()
    }

    func gracePeriod(appID: StoreApp.ID) async throws -> GracePeriodSetting? {
        guard let resource = try await client.subscriptionGracePeriod(appID: appID) else { return nil }
        return GracePeriodSetting(
            id: resource.id, isOn: resource.attributes.optIn == true,
            duration: resource.attributes.duration.flatMap(GracePeriodSetting.Duration.init(rawValue:))
        )
    }

    func turnOnGracePeriod(_ setting: GracePeriodSetting, duration: GracePeriodSetting.Duration) async throws {
        try await client.turnOnSubscriptionGracePeriod(id: setting.id, duration: duration.rawValue)
    }

    private struct PendingReport: Sendable {
        var id: String
        var kind: AppleReportKind
        var isDetailed: Bool
        var processing: AnalyticsDay
    }

    private struct PendingInstance: Sendable {
        var id: String
        var kind: EngagementReportKind
        var isDetailed: Bool
        var processing: AnalyticsDay
    }

    private struct SalesJob: Sendable {
        var day: AnalyticsDay
        var isActive: Bool
    }

    /// Every segment of one instance, read into facts.
    private static func read(_ instance: PendingInstance, appID: String, client: AppStoreConnectClient) async throws -> EngagementBatch {
        var facts: [EngagementFact] = []
        var eventFacts: [InAppEventFact] = []
        for segment in try await client.analyticsReportSegments(instanceID: instance.id) {
            guard let url = segment.attributes.url else { continue }
            guard let table = try await DelimitedTable(data: client.downloadAnalyticsSegment(url)) else {
                throw AppStoreConnectError.unexpectedPayload
            }
            switch instance.kind {
            case .engagement: facts += EngagementReportParser.engagement(table, appID: appID)
            case .downloads: facts += EngagementReportParser.downloads(table, appID: appID)
            }
            eventFacts += EngagementReportParser.inAppEvents(table, kind: instance.kind, appID: appID)
        }
        return EngagementBatch(
            instanceID: instance.id, kind: instance.kind, isDetailed: instance.isDetailed, processing: instance.processing,
            facts: EngagementFact.merged(facts), eventFacts: InAppEventFact.merged(eventFacts)
        )
    }

    /// Every segment of one newer report's instance, read into facts.
    private static func read(_ instance: PendingReport, appID: String, client: AppStoreConnectClient) async throws -> ReportBatch {
        var facts: [ReportFact] = []
        for segment in try await client.analyticsReportSegments(instanceID: instance.id) {
            guard let url = segment.attributes.url else { continue }
            guard let table = try await DelimitedTable(data: client.downloadAnalyticsSegment(url)) else {
                throw AppStoreConnectError.unexpectedPayload
            }
            facts += AppleReportParser.facts(table, kind: instance.kind, appID: appID)
        }
        return ReportBatch(
            instanceID: instance.id, kind: instance.kind, isDetailed: instance.isDetailed, processing: instance.processing,
            facts: ReportFact.merged(facts)
        )
    }

    /// One day's reports. A day that fails no longer throws the whole read
    /// away (Alba's 180 days were lost to it): it's left unread and named,
    /// and the days that loaded are kept. A key that's refused stops all.
    private static func readKeepingFailure(_ job: SalesJob, vendorNumber: String, client: AppStoreConnectClient) async throws -> SalesDownload {
        do {
            return try await read(job, vendorNumber: vendorNumber, client: client.failingAtOnce)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as AppStoreConnectError where stopsEveryDay(error) {
            throw error
        } catch {
            var failed = SalesDownload()
            if !job.isActive { failed.failedDays = [job.day] }
            if case AppStoreConnectError.rateLimited = error { failed.isRateLimited = true }
            failed.failure = AppleErrorCopy(String(localized: "Sales didn’t load.", comment: "kind:error"), error: error)
            return failed
        }
    }

    /// A refused or unknown key fails every day the same way.
    private static func stopsEveryDay(_ error: AppStoreConnectError) -> Bool {
        switch error {
        case .unauthorized, .forbidden: true
        default: false
        }
    }

    /// Apple answers "Invalid vendor number specified" (400) to the
    /// subscriber and active-subscription reports of a vendor with nobody
    /// subscribed yet, though the same number reads the event report.
    /// The event report still fails on a number that's really wrong.
    private static func meansNobodySubscribed(_ error: any Error) -> Bool {
        guard case let AppStoreConnectError.server(400, code, detail, _) = error else { return false }
        return AppStoreConnectError.code(code, isUnder: "PARAMETER_ERROR.INVALID") && (detail ?? "").localizedCaseInsensitiveContains("vendor")
    }

    /// Apple's subscription reports answer "Invalid vendor number" both to
    /// a wrong number and to a vendor nobody subscribed to yet (Alba). The
    /// Sales report tells them apart: it knows every vendor that has
    /// downloads, so a number it takes is right and the 400s mean "no
    /// subscriptions yet".
    private static func checkVendorNumber(_ vendorNumber: String, before days: [AnalyticsDay], client: AppStoreConnectClient) async throws {
        guard let newest = days.max() else { return }
        do {
            _ = try await client.salesReport(vendorNumber: vendorNumber, type: "SALES", subType: "SUMMARY", version: "1_0", date: newest.adding(-1).iso)
        } catch where meansNobodySubscribed(error) {
            throw SalesVendorNumberError(vendorNumber: vendorNumber)
        }
    }

    /// One of a day's reports: its rows, nothing because nobody subscribed
    /// to the vendor yet, or not there (404).
    private enum DayReport {
        case table(DelimitedTable)
        case nobodySubscribed
        case missing
    }

    private static func read(_ job: SalesJob, vendorNumber: String, client: AppStoreConnectClient) async throws -> SalesDownload {
        let date = job.day.iso
        func report(_ type: String, _ subType: String) async throws -> DayReport {
            do {
                let data = try await client.salesReport(vendorNumber: vendorNumber, type: type, subType: subType, version: "1_3", date: date)
                guard let data else { return .missing }
                guard let table = DelimitedTable(data: data) else { throw AppStoreConnectError.unexpectedPayload }
                return .table(table)
            } catch where meansNobodySubscribed(error) {
                return .nobodySubscribed
            }
        }
        var result = SalesDownload()
        if job.isActive {
            switch try await report("SUBSCRIPTION", "SUMMARY") {
            case let .table(table):
                result.activeDays = [job.day]
                result.active = SalesReportParser.active(table, day: job.day)
            case .nobodySubscribed: result.activeDays = [job.day]
            case .missing: result.missingActiveDays = [job.day]
            }
            return result
        }
        let events = try await report("SUBSCRIPTION_EVENT", "SUMMARY")
        let subscribers = try await report("SUBSCRIBER", "DETAILED")
        if case .missing = events, case .missing = subscribers {
            result.missingDays = [job.day]
            return result
        }
        result.days = [job.day]
        if case let .table(table) = events { result.events = SalesReportParser.events(table, fallbackDay: job.day) }
        if case let .table(table) = subscribers { result.subscribers = SalesReportParser.subscribers(table, fallbackDay: job.day) }
        return result
    }
}
