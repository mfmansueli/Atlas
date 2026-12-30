//
//  SentVersionDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The version on the pages beside the Store Page (board 106, README-DS
/// §20), for Lumen Journal 1.4 (`-AtlasDebugScene <id>`):
///
/// - Screenshots: `sh-live` (nothing started after 1.3), `sh-editing`,
///   `sh-waiting`, `sh-review`, `sh-accepted`, `sh-pending`,
///   `sh-pending-apple`, `sh-rejected`, `sh-out`; `sh-video-processing`
///   and `sh-video-refused`: 1.4's App Previews still with Apple's
///   processing, or refused by it.
/// - App Information's General: the same with `in-`.
/// - In-App Events: `ev-goes`, `ev-sent`, `ev-out`: Mood Calendar going
///   with 1.4, sent with it, and on the App Store.
///
/// The Store Page's are `StoreVersionDebugScenes`; the Overview's are
/// `OverviewDebugScenes`.
enum SentVersionDebugScenes {
    /// Where the version is when a scene starts.
    static let phases: [String: SampleReleasePhase] = [
        "sh-live": .notStarted, "sh-editing": .prepare, "sh-waiting": .waiting, "sh-review": .review, "sh-accepted": .accepted,
        "sh-pending": .pending, "sh-pending-apple": .processing, "sh-rejected": .rejected, "sh-out": .phased,
        "sh-video-processing": .prepare, "sh-video-refused": .prepare,
        "in-live": .notStarted, "in-editing": .prepare, "in-waiting": .waiting, "in-review": .review, "in-accepted": .accepted,
        "in-pending": .pending, "in-pending-apple": .processing, "in-rejected": .rejected, "in-out": .phased,
        "ev-goes": .prepare, "ev-sent": .review, "ev-out": .phased,
    ]

    static let ids = phases.keys.sorted()

    /// One for the launch: a scene is made again on every render, and the
    /// page and the release card have to follow the same version.
    @MainActor private static let states = phases.mapValues { SampleReleaseState($0) }

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard let phase = phases[id], let state = states[id] else { return nil }
        var services = WorkspaceServices.debug
        var storePage = SampleStorePageServices(releaseState: state)
        storePage.whatsNew = SampleReleaseData.whatsNew
        let screenshots = screenshots
        screenshots.appPreviewDelivery = appPreviewDelivery(id)
        storePage.screenshots = screenshots
        services.storePage = storePage
        services.release = SampleReleaseServices(state: state)
        var appInformation = SampleAppInformationServices()
        appInformation.releaseState = state
        appInformation.opening = SampleAppInformationServices.Opening { $0.page = .general }
        services.appInformation = appInformation
        services.inAppEvents = SampleInAppEventsServices(events: events(phase))
        if id.hasPrefix("ev-") { InAppEventsDebugLaunch.pending = InAppEventsDebugLaunch(eventID: SampleInAppEventsData.moodID, opensEvent: false) }
        return SuggestionsDebugScenes.with(.connected, DebugMainScene(
            services: services, section: section(id), pendingChanges: [], suggestions: SuggestionsSampleData.store(), release: SampleReleaseData.store(phase)
        ))
    }

    private static func appPreviewDelivery(_ id: String) -> ScreenshotDeliveryState? {
        switch id {
        case "sh-video-processing": ScreenshotDeliveryState(state: "PROCESSING")
        case "sh-video-refused":
            ScreenshotDeliveryState(state: "FAILED", errors: [
                ScreenshotDeliveryMessage(code: "MOV_RESAVE_STEREO", description: "Your app preview contains unsupported audio."),
            ])
        default: nil
        }
    }

    /// Lumen's screenshots on the language page, English open, kept off the
    /// disk.
    @MainActor private static var screenshots: SampleScreenshotsServices {
        let center = ScreenshotsDocumentCenter.shared
        center.diskStore = nil
        let screenshots = SampleScreenshotsServices(
            opening: ScreenshotsSampleOpening { $0.pageLocale = StoreLocaleCatalog.locale(code: "en-US") }, documentCenter: center
        )
        screenshots.storeArtwork = SampleStoreArtwork.live
        screenshots.opensLanguagePage = true
        return screenshots
    }

    private static func section(_ id: String) -> AppWorkspaceSection {
        switch id.prefix(2) {
        case "sh": .screenshots
        case "in": .appInformation
        default: .inAppEvents
        }
    }

    /// The sample events, with Mood Calendar where 1.4 is: two weeks that
    /// start in ten days, or started two days ago once it's out.
    private static func events(_ phase: SampleReleasePhase) -> [InAppEvent] {
        let isOut = [.phased, .paused, .live].contains(phase)
        return SampleInAppEventsData.events(moodStartsIn: isOut ? -2 : 10).map { event in
            guard event.id == SampleInAppEventsData.moodID else { return event }
            var event = event
            switch phase {
            case .waiting: event.state = .waitingForReview
            case .review: event.state = .inReview
            case .accepted: event.state = .accepted
            case .pending, .processing: event.state = .approved
            case .phased, .paused, .live: event.state = .published
            default: break
            }
            return event
        }
    }
}
#endif
