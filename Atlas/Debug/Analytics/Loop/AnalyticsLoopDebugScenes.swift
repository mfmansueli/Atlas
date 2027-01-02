//
//  AnalyticsLoopDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Boards 95 and 96's DEBUG scenes (`-AtlasDebugScene <id>`), Alba's
/// numbers on the sample app Fieldnote Scanner, Nov 6–27, today Nov 29.
/// The canvas's own ids (`a`, `b-out`…) are aliases of these.
///
/// - Board 95, the two paths: `an-paths` (a), `an-paths-det` (a-det, How
///   these two numbers are made open), `an-paths-big` (a-big, Lumen),
///   `an-paths-load` (a-load), `an-paths-empty` (a-empty, 3 downloads),
///   `an-paths-err` (a-err, the check failed with 503), `an-paths-day`
///   and `an-paths-day-new` (Lumen, the balloon over a bar, and over one
///   still arriving).
/// - Board 96, "Is this you?": `an-own` (b), `an-own-det` (b-det, Why?
///   open), `an-own-out` (b-out, Italy left out with its toast),
///   `an-own-real` (b-real), `an-own-bd` (b-bd, Break It Down with Italy
///   greyed), `an-own-load` (b-load), `an-own-err` (b-err).
enum AnalyticsLoopDebugScenes {
    typealias AppIDs = DebugFixtures.AppID
    typealias Data = DebugTwoPathData

    /// The canvas's scene ids for these.
    static let aliases = [
        "a": "an-paths", "a-det": "an-paths-det", "a-big": "an-paths-big", "a-load": "an-paths-load", "a-empty": "an-paths-empty",
        "a-err": "an-paths-err", "b": "an-own", "b-det": "an-own-det", "b-out": "an-own-out", "b-real": "an-own-real", "b-bd": "an-own-bd",
        "b-load": "an-own-load", "b-err": "an-own-err",
    ]

    /// Italy's signs: this Mac's region and both ratings.
    private static let italy = AnalyticsLoopDebugSetup(macRegion: "IT", ratings: Data.italianRatings)

    @MainActor
    static func view(for id: String) -> AnyView? {
        pathsScene(id) ?? ownScene(id)
    }

    @MainActor
    private static func pathsScene(_ id: String) -> AnyView? {
        switch id {
        case "an-paths":
            return scene(loop: AnalyticsLoopDebugSetup())
        case "an-paths-det":
            return scene(loop: AnalyticsLoopDebugSetup(opensDetails: true))
        case "an-paths-big":
            return bigAppScene(AnalyticsLoopDebugSetup())
        case "an-paths-day":
            return bigAppScene(AnalyticsLoopDebugSetup(opensBar: 20))
        case "an-paths-day-new":
            return bigAppScene(AnalyticsLoopDebugSetup(opensBar: 1))
        case "an-paths-load":
            // Lumen's sales are in; its store-page reports are being read.
            let store = SampleAnalyticsData.store()
            store.load(
                appID: AppIDs.lumen,
                record: AnalyticsAppRecord(askedOn: SampleAnalyticsData.date(month: 5, day: 10), lastChecked: SampleAnalyticsData.today, announcedArrival: true)
            )
            store.setActivity(.loading(finished: 0), for: AppIDs.lumen)
            return scene(app: AppIDs.lumen, store: store, services: SampleAnalyticsServices(neverFinishes: true), loop: AnalyticsLoopDebugSetup())
        case "an-paths-empty":
            return scene(store: Data.store(archive: Data.fewArchive), loop: AnalyticsLoopDebugSetup())
        case "an-paths-err":
            let store = Data.store()
            store.setFailure(
                AppleErrorCopy(summary: String(localized: "Analytics didn’t load."), details: "App Store Connect answered 503 (busy)."),
                for: AppIDs.fieldnote
            )
            return scene(store: store, loop: AnalyticsLoopDebugSetup())
        default:
            return nil
        }
    }

    /// Lumen, with enough downloads to see both ways in every bar.
    @MainActor
    private static func bigAppScene(_ setup: AnalyticsLoopDebugSetup) -> AnyView {
        let store = SampleAnalyticsData.store()
        store.load(
            appID: AppIDs.lumen,
            record: AnalyticsAppRecord(
                askedOn: SampleAnalyticsData.date(month: 5, day: 10), lastChecked: SampleAnalyticsData.today, announcedArrival: true
            ),
            archive: Data.lumenArchive, reports: SampleReportsData.lumen, gracePeriod: SampleReportsData.lumenGracePeriod
        )
        return scene(app: AppIDs.lumen, store: store, loop: setup)
    }

    @MainActor
    private static func ownScene(_ id: String) -> AnyView? {
        var setup = italy
        switch id {
        case "an-own":
            return scene(loop: setup)
        case "an-own-det":
            setup.opensDetails = true
            return scene(loop: setup)
        case "an-own-out":
            setup.answer = .leaveOut("IT")
            return scene(loop: setup)
        case "an-own-real":
            setup.answer = .keepIn("IT")
            return scene(loop: setup)
        case "an-own-bd":
            return scene(store: Data.store(leftOut: ["IT"]), tab: .breakDown, loop: setup)
        case "an-own-load":
            setup.answer = .recalculating("IT")
            return scene(store: Data.store(leftOut: ["IT"]), loop: setup)
        case "an-own-err":
            setup.answer = .failed("IT")
            return scene(store: Data.store(leftOut: ["IT"]), loop: setup)
        default:
            return nil
        }
    }

    @MainActor
    private static func scene(
        app: StoreApp.ID = AppIDs.fieldnote,
        store: AnalyticsStore? = nil,
        services analytics: SampleAnalyticsServices = SampleAnalyticsServices(),
        tab: AnalyticsTab = .overview,
        loop: AnalyticsLoopDebugSetup
    ) -> AnyView {
        var services = WorkspaceServices.debug
        services.analytics = analytics
        services.release = SampleReleaseServices(state: SampleAnalyticsData.release)
        AnalyticsDebugLaunch.pending = AnalyticsDebugLaunch(tab: tab, loop: loop)
        return AnyView(DebugMainScene(
            services: services, selectedAppID: app, section: .analytics, pendingChanges: [], pushRecords: SampleAnalyticsData.pushRecords,
            analytics: store ?? Data.store(), release: SampleReleaseData.store(.phased)
        ))
    }
}
#endif
