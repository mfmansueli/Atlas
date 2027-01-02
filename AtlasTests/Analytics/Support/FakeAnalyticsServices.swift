//
//  FakeAnalyticsServices.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Analytics services that answer from what the test sets, and remember
/// what was asked.
@MainActor
final class FakeAnalyticsServices: AnalyticsServices {
    var status = AnalyticsRequestStatus(requestIDs: ["r1"], hasOngoing: true)
    var askError: (any Error)?
    var salesError: (any Error)?
    var batches: [EngagementBatch] = []
    var sales = SalesDownload()
    var reports = ReportsDownload()
    var periods = PeriodDownload()
    /// What Apple answers when asked for reports: the new requests' IDs.
    var made = ["r1"]
    /// The one-time snapshot's request; nil when Apple refuses it.
    var snapshot: String?
    /// How many times Apple's limit is waited out; 0, it's for the next
    /// check. `onOutlast` is what changes meanwhile.
    var waitsLeft = 0
    var onOutlast: () -> Void = {}
    private(set) var reportLooks = 0
    private(set) var asked: [StoreApp.ID] = []
    /// Whether each ask wanted another one-time snapshot.
    private(set) var askedAgain: [Bool] = []
    private(set) var snapshotAsks = 0
    private(set) var stopped: [StoreApp.ID] = []
    /// The requests each stop removed; nil for all of them.
    private(set) var stoppedRequests: [[String]?] = []
    /// The weekly or monthly files each check looked for.
    private(set) var periodLooks: [[ReportGranularity]] = []
    private(set) var knownInstances: [Set<String>] = []
    private(set) var salesDays: [[AnalyticsDay]] = []
    private(set) var activeDays: [[AnalyticsDay]] = []

    func requestStatus(appID _: StoreApp.ID) async throws -> AnalyticsRequestStatus { status }

    func askForReports(appID: StoreApp.ID, snapshotAgain: Bool) async throws -> [String] {
        if let askError { throw askError }
        asked.append(appID)
        askedAgain.append(snapshotAgain)
        return made
    }

    func askForSnapshot(appID _: StoreApp.ID) async throws -> String? {
        snapshotAsks += 1
        return snapshot
    }

    func stopReports(appID: StoreApp.ID, requestIDs: [String]?) async throws {
        stopped.append(appID)
        stoppedRequests.append(requestIDs)
    }

    func downloadReports(appID _: StoreApp.ID, known: Set<String>) async throws -> ReportsDownload {
        reportLooks += 1
        var download = reports
        download.batches.removeAll { known.contains($0.instanceID) }
        return download
    }

    func outlastWait() async throws -> Bool {
        guard waitsLeft > 0 else { return false }
        waitsLeft -= 1
        onOutlast()
        return true
    }

    func downloadPeriods(appID _: StoreApp.ID, granularities: [ReportGranularity], known: Set<String>) async throws -> PeriodDownload {
        periodLooks.append(granularities)
        var download = periods
        download.batches.removeAll { known.contains($0.instanceID) }
        return download
    }

    func downloadEngagement(appID _: StoreApp.ID, known: Set<String>) async throws -> [EngagementBatch] {
        knownInstances.append(known)
        return batches.filter { !known.contains($0.instanceID) }
    }

    func downloadSales(vendorNumber _: String, days: [AnalyticsDay], activeDays: [AnalyticsDay]) async throws -> SalesDownload {
        if let salesError { throw salesError }
        salesDays.append(days)
        self.activeDays.append(activeDays)
        var download = sales
        download.days = days
        download.activeDays = activeDays
        return download
    }
}
