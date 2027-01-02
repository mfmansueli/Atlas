//
//  AnalyticsCountDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Analytics states about what Apple's files count, "today" Nov 11, 2026:
///
/// - `an-month`: Quiet Timer by referrer, from Apple's October file, since
///   the daily ones leave out sites that send one or two people a day.
/// - `an-once`: Tempo, which sells no subscription, with money from a
///   lifetime unlock.
/// - `an-reports-old`: Reports from Apple with days read before Atlas
///   counted everyone.
enum AnalyticsCountDebugScenes {
    typealias AppIDs = DebugFixtures.AppID
    typealias Data = SampleAnalyticsData

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "an-month":
            AnalyticsDebugScenes.scene(app: AppIDs.quiet, store: monthStore, launch: AnalyticsDebugLaunch(tab: .breakDown, dimension: .referrer))
        case "an-once":
            AnalyticsDebugScenes.scene(app: AppIDs.tempo, store: purchasesStore, services: SampleAnalyticsServices(fixedContext: purchasesContext))
        case "an-reports-old":
            AnalyticsDebugScenes.scene(store: olderReaderStore, launch: AnalyticsDebugLaunch(opensReports: true))
        default:
            nil
        }
    }

    private static let record = AnalyticsAppRecord(askedOn: Data.date(month: 5, day: 10), lastChecked: Data.today, announcedArrival: true)

    @MainActor private static let monthStore: AnalyticsStore = {
        let store = Data.store()
        store.load(
            appID: AppIDs.quiet, record: record, archive: Data.archive(days: 120, impressions: 38, views: 2.4, downloads: 0.9, seed: 9),
            reports: SampleReportsData.quiet, periods: DebugPeriodsData.october
        )
        return store
    }()

    private static let lifetimeID = "6480001234"

    private static var purchasesContext: AnalyticsContext {
        var context = Data.context
        context.products = SoldProducts(oneTime: [lifetimeID: "Tempo Lifetime"])
        return context
    }

    @MainActor private static let purchasesStore: AnalyticsStore = {
        let store = Data.store()
        var builder = SampleReportsData.Builder()
        for (back, source, cents) in [(2, "App Store Search", 2124), (5, "App Store Search", 2124), (9, "Web Referrer", 1890), (16, "App Store Search", 2124)] {
            builder.add(.purchases, day: Data.through.adding(-back), values: [
                "In-app purchases", "Tempo Lifetime", lifetimeID, source, "", "", "Product page", "", "iPhone", "US",
            ], counts: [1, cents])
        }
        store.load(
            appID: AppIDs.tempo, record: record, archive: Data.archive(days: 120, impressions: 800, views: 57.5, downloads: 7.6, seed: 3),
            reports: builder.archive(firstChecked: Data.date(month: 11, day: 1))
        )
        return store
    }()

    @MainActor private static let olderReaderStore: AnalyticsStore = {
        let store = Data.store()
        var reports = SampleReportsData.lumen
        reports.reader = nil
        reports.detailed = nil
        // That Atlas read no Detailed file apart.
        reports.processed = reports.processed.filter { !$0.key.contains("detailed") }
        reports.rereadForNewerReader()
        store.load(appID: AppIDs.lumen, record: record, archive: Data.lumenArchive, reports: reports, gracePeriod: SampleReportsData.lumenGracePeriod)
        return store
    }()
}
#endif
