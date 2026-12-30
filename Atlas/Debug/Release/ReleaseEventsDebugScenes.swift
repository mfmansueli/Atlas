//
//  ReleaseEventsDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The Submit sheet's In-App Event states (`-AtlasDebugScene <id>`), with
/// Lumen Journal 1.4 and its Mood Calendar event, What's New and
/// encryption answered:
///
/// - `rel-sheet-ev-missing`: the event has no deep link: it needs
///   something first, with Fix….
/// - `rel-sheet-ev-unclaimed`: its lumen:// link isn't in Lumen's
///   project: it needs something first.
/// - `rel-sheet-ev-unchecked`: the project declares lumen://, nobody
///   checked the event: ready.
/// - `rel-sheet-ev-older`: Claude Code found it opens in build 212, and
///   211 is chosen: ready, with a caution.
/// - `rel-sheet-ev-fails`: Claude Code found it doesn't open yet: ready,
///   with a caution.
/// - `rel-sheet-ev-dates`: its card was set to show from Nov 16 at 00:00
///   GMT, which has passed (the clock is at 12:00): it needs something
///   first, with Fix… on its dates.
/// - `rel-sheet-ev-soon`: it starts in 20 hours: ready, with a caution
///   about App Review's time.
enum ReleaseEventsDebugScenes {
    typealias AppIDs = DebugFixtures.AppID
    typealias Links = InAppEventsDeepLinkDebugScenes

    static let ids = [
        "rel-sheet-ev-missing", "rel-sheet-ev-unclaimed", "rel-sheet-ev-unchecked", "rel-sheet-ev-older", "rel-sheet-ev-fails", "rel-sheet-ev-dates",
        "rel-sheet-ev-soon",
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "rel-sheet-ev-missing":
            var mood = SampleInAppEventsData.mood
            mood.deepLink = nil
            return scene(claims: Links.claims(declaresScheme: true), events: [SampleInAppEventsData.winter, mood, SampleInAppEventsData.gratitude])
        case "rel-sheet-ev-unclaimed":
            return scene(claims: Links.claims(declaresScheme: false))
        case "rel-sheet-ev-unchecked":
            return scene(claims: Links.claims(declaresScheme: true))
        case "rel-sheet-ev-older":
            return scene(claims: Links.claims(declaresScheme: true), report: Links.report(opens: true), buildID: "build-211")
        case "rel-sheet-ev-fails":
            return scene(claims: Links.claims(declaresScheme: true), report: Links.report(opens: false))
        case "rel-sheet-ev-dates":
            var mood = SampleInAppEventsData.mood
            mood.schedules[0].publishStart = SampleInAppEventsData.date(month: 11, day: 16, hour: 0)
            return scene(claims: Links.claims(declaresScheme: true), events: [SampleInAppEventsData.winter, mood, SampleInAppEventsData.gratitude])
        case "rel-sheet-ev-soon":
            let events = [SampleInAppEventsData.winter, InAppEventsDatesDebugScenes.soonMood, SampleInAppEventsData.gratitude]
            return scene(claims: Links.claims(declaresScheme: true), events: events)
        default:
            return nil
        }
    }

    @MainActor
    private static func scene(
        claims: ProjectLinkClaimsState, report: InAppEventDeepLinkReport? = nil, events: [InAppEvent]? = nil, buildID: ReleaseBuild.ID? = nil
    ) -> AnyView {
        ProjectLinkClaimsCenter.shared.pin(claims, for: AppIDs.lumen)
        let store = SampleInAppEventsData.store()
        if let report { store.setDeepLinkReport(report, for: AppIDs.lumen) }
        var services = ReleaseDebugScenes.services(.prepare, encryption: .exempt)
        services.inAppEvents = SampleInAppEventsServices(events: events)
        var storePage = SampleStorePageServices()
        storePage.whatsNew = SampleReleaseData.whatsNew.merging([SampleReleaseData.missingLocale: SampleReleaseData.suggestedWhatsNew]) { _, new in new }
        services.storePage = storePage
        ReleaseDebugLaunch.pending = ReleaseDebugLaunch(opens: .version, encryption: .exempt, buildID: buildID)
        return AnyView(DebugMainScene(
            services: services, selectedAppID: AppIDs.lumen, section: .overview, pendingChanges: [], suggestions: FieldSuggestionStore(),
            events: store, release: SampleReleaseData.store(.prepare)
        ))
    }
}
#endif
