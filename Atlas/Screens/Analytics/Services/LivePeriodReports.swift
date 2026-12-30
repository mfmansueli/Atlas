//
//  LivePeriodReports.swift
//  Atlas
//

import Foundation

/// Apple's weekly and monthly report files, read apart from the daily ones
/// (`PeriodArchive`).
struct LivePeriodReports {
    let client: AppStoreConnectClient

    /// Files read at once.
    private static let width = 6
    /// Files read in one look, the newest first: a snapshot lists years of
    /// months. The rest come at the next checks.
    static let limit = 60

    /// Which of Apple's reports a file belongs to.
    private enum Report: Hashable, Sendable {
        case engagement(EngagementReportKind)
        case report(AppleReportKind, isDetailed: Bool)
    }

    /// One file to read.
    private struct Pending: Sendable {
        var id: String
        var granularity: ReportGranularity
        var report: Report
        var processing: AnalyticsDay
    }

    func download(appID: StoreApp.ID, granularities: [ReportGranularity], known: Set<String>) async throws -> PeriodDownload {
        let requests = try await client.analyticsReportRequests(appID: appID).filter { $0.attributes.stoppedDueToInactivity != true }
        var pending: [Pending] = []
        for request in requests {
            // The weeks before Atlas was asked add nothing the months don't.
            let isSnapshot = request.attributes.accessType == "ONE_TIME_SNAPSHOT"
            let granularities = isSnapshot ? granularities.filter { $0 == .monthly } : granularities
            guard !granularities.isEmpty else { continue }
            let reports = try await client.analyticsReports(requestID: request.id, category: nil)
            for (id, report) in Self.wanted(reports.compactMap { report in report.attributes.name.map { (report.id, $0) } }) {
                for granularity in granularities {
                    let instances = try await client.analyticsReportInstances(reportID: id, granularity: granularity.rawValue)
                    for instance in instances where !known.contains(instance.id) {
                        guard let processing = instance.attributes.processingDate.flatMap(AnalyticsDay.init(iso:)) else { continue }
                        pending.append(Pending(id: instance.id, granularity: granularity, report: report, processing: processing))
                    }
                }
            }
        }
        pending.sort { ($0.processing, $0.id) > ($1.processing, $1.id) }
        var download = try await read(Array(pending.prefix(Self.limit)), appID: appID)
        download.remaining = max(0, pending.count - Self.limit)
        return download
    }

    /// Which of the listed reports are read, by name: the funnel's two in
    /// their Detailed variant (only it names pages, referrers and
    /// campaigns), the newer ones in both, or in the one Apple makes.
    /// Those with daily files only (subscription states, retention,
    /// widgets) list no weekly or monthly one.
    private static func wanted(_ reports: [(id: String, name: String)]) -> [(id: String, report: Report)] {
        reports.compactMap { id, name in
            let isDetailed = name.lowercased().contains("detailed")
            if let kind = AppleReportKind.kind(reportName: name) { return (id, .report(kind, isDetailed: isDetailed && kind.namesPages)) }
            guard isDetailed, let kind = EngagementReportKind.allCases.first(where: { $0.matches(reportName: name) }) else { return nil }
            return (id, .engagement(kind))
        }
    }

    private func read(_ pending: [Pending], appID: StoreApp.ID) async throws -> PeriodDownload {
        let client = client
        var download = PeriodDownload()
        try await withThrowingTaskGroup(of: PeriodBatch?.self) { group in
            var iterator = pending.makeIterator()
            var running = 0
            while running < Self.width, let file = iterator.next() {
                group.addTask { try await Self.readUnlessLimited(file, appID: appID, client: client) }
                running += 1
            }
            while let result = try await group.next() {
                guard let batch = result else {
                    download.failure = AppleErrorCopy(
                        String(localized: "Some reports didn’t load.", comment: "kind:error"), error: AppStoreConnectError.rateLimited
                    )
                    continue
                }
                download.batches.append(batch)
                if download.failure == nil, let file = iterator.next() {
                    group.addTask { try await Self.readUnlessLimited(file, appID: appID, client: client) }
                }
            }
        }
        return download
    }

    /// nil when Apple's hourly limit was reached.
    private static func readUnlessLimited(_ file: Pending, appID: StoreApp.ID, client: AppStoreConnectClient) async throws -> PeriodBatch? {
        do {
            return try await read(file, appID: appID, client: client)
        } catch AppStoreConnectError.rateLimited {
            return nil
        }
    }

    private static func read(_ file: Pending, appID: StoreApp.ID, client: AppStoreConnectClient) async throws -> PeriodBatch {
        var tables: [DelimitedTable] = []
        for segment in try await client.analyticsReportSegments(instanceID: file.id) {
            guard let url = segment.attributes.url else { continue }
            guard let table = try await DelimitedTable(data: client.downloadAnalyticsSegment(url)) else {
                throw AppStoreConnectError.unexpectedPayload
            }
            tables.append(table)
        }
        switch file.report {
        case let .engagement(kind):
            let facts = tables.flatMap { table in
                switch kind {
                case .engagement: EngagementReportParser.engagement(table, appID: appID)
                case .downloads: EngagementReportParser.downloads(table, appID: appID)
                }
            }
            return PeriodBatch.engagement(file.id, kind: kind, granularity: file.granularity, processing: file.processing, facts: facts)
        case let .report(kind, isDetailed):
            let facts = ReportFact.merged(tables.flatMap { AppleReportParser.facts($0, kind: kind, appID: appID) })
            return PeriodBatch(
                instanceID: file.id, granularity: file.granularity, processing: file.processing,
                content: .report(kind, isDetailed: isDetailed, facts)
            )
        }
    }
}
