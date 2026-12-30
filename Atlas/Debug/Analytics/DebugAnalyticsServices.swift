//
//  DebugAnalyticsServices.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Analytics without Apple: asking succeeds (or is refused for the key's
/// role), and downloads bring nothing, since scenes load their facts into
/// the store directly.
struct DebugAnalyticsServices: AnalyticsServices {
    /// Asking is refused as for an App Manager key.
    var keyCannotAsk = false
    /// A download that never ends, for the loading scene.
    var neverFinishes = false
    /// Check Now finds Lumen's store-page reports (an-flow: asked, waiting,
    /// then the Overview).
    var deliversOnCheck = false
    var fixedContext: AnalyticsContext? = DebugAnalyticsData.context

    func requestStatus(appID _: StoreApp.ID) async throws -> AnalyticsRequestStatus {
        if neverFinishes { try await Task.sleep(for: .seconds(3600)) }
        return AnalyticsRequestStatus(requestIDs: ["debug"], hasOngoing: true)
    }

    func askForReports(appID _: StoreApp.ID, snapshotAgain _: Bool) async throws -> [String] {
        if keyCannotAsk { throw AppStoreConnectError.forbidden(detail: nil) }
        return ["debug"]
    }

    func askForSnapshot(appID _: StoreApp.ID) async throws -> String? { nil }

    func stopReports(appID _: StoreApp.ID, requestIDs _: [String]?) async throws {}

    func downloadEngagement(appID _: StoreApp.ID, known: Set<String>) async throws -> [EngagementBatch] {
        guard deliversOnCheck, !known.contains(Self.flowInstance) else { return [] }
        let archive = DebugAnalyticsData.lumenArchive
        guard let last = archive.lastDay else { return [] }
        return [EngagementBatch(instanceID: Self.flowInstance, kind: .engagement, isDetailed: false, processing: last, facts: archive.facts)]
    }

    private static let flowInstance = "debug-flow"

    func downloadSales(vendorNumber _: String, days _: [AnalyticsDay], activeDays _: [AnalyticsDay]) async throws -> SalesDownload {
        SalesDownload()
    }
}
#endif
