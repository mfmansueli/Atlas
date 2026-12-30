//
//  StorePreviewDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The App Store preview on Store Page (README-Redesign, “On the App Store
/// preview”), Lumen Journal's in English (U.S.), with the Oct 12 sets drawn
/// (`-AtlasDebugScene <id>`):
///
/// - `sp-event`: the Store Page editor; the App Preview (0:24) and five
///   screenshots, then Mood Calendar happening now (published, today to two
///   weeks from now).
/// - `sp-event-upcoming`: Mood Calendar published, its card up since today
///   and starting in three days: "Upcoming".
/// - `sp-preview`: the App Preview and five screenshots, no event live
///   (Mood Calendar is still a draft): no card.
/// - `sp-preview-noapp`: the Store Page editor; screenshots only, no App
///   Preview, no event.
/// - `sp-preview-suggested`: the Store Page editor in German on Suggested:
///   Claude Code's three shorter captions drawn on screenshots 2, 3 and 5,
///   in purple rings.
/// - `sp-preview-loading`: each screenshot takes 8 seconds to download.
enum StorePreviewDebugScenes {
    static let ids = ["sp-event", "sp-event-upcoming", "sp-preview", "sp-preview-noapp", "sp-preview-suggested", "sp-preview-loading"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "sp-event": scene(events: liveEvents)
        case "sp-event-upcoming": scene(events: [SampleInAppEventsData.winter, upcomingMood])
        case "sp-preview": scene(events: SampleInAppEventsData.events)
        case "sp-preview-noapp": scene(events: SampleInAppEventsData.events, hidesAppPreviews: true)
        case "sp-preview-suggested": scene(events: SampleInAppEventsData.events, locale: .german)
        case "sp-preview-loading": scene(events: SampleInAppEventsData.events, imageDelay: .seconds(8))
        default: nil
        }
    }

    /// Mood Calendar approved and published, running from the start of
    /// today for two weeks, so the scene shows it whatever the date.
    static var liveMood: InAppEvent {
        var mood = SampleInAppEventsData.mood
        mood.state = .published
        let start = Calendar.gmtGregorian.startOfDay(for: .now)
        mood.schedules[0].publishStart = start
        mood.schedules[0].eventStart = start
        mood.schedules[0].eventEnd = Calendar.gmtGregorian.date(byAdding: .day, value: 14, to: start)
        return mood
    }

    /// Mood Calendar published, its card showing from the start of today,
    /// the event from three days later for two weeks.
    static var upcomingMood: InAppEvent {
        var mood = liveMood
        let shows = Calendar.gmtGregorian.startOfDay(for: .now)
        let start = Calendar.gmtGregorian.date(byAdding: .day, value: 3, to: shows)
        mood.schedules[0].publishStart = shows
        mood.schedules[0].eventStart = start
        mood.schedules[0].eventEnd = start.flatMap { Calendar.gmtGregorian.date(byAdding: .day, value: 14, to: $0) }
        return mood
    }

    static var liveEvents: [InAppEvent] {
        [SampleInAppEventsData.winter, liveMood, SampleInAppEventsData.gratitude]
    }

    @MainActor
    private static func scene(
        events: [InAppEvent], hidesAppPreviews: Bool = false, locale: StoreLocale = .englishUS, imageDelay: Duration? = nil
    ) -> AnyView {
        let screenshots = SampleScreenshotsServices()
        screenshots.drawsPushedLiveSets = true
        screenshots.hidesAppPreviews = hidesAppPreviews
        screenshots.liveImageDelay = imageDelay
        var storePage = SampleStorePageServices()
        storePage.screenshots = screenshots
        storePage.opening = SampleStorePageServices.Opening { $0.openEditor(locale) }
        var services = WorkspaceServices.debug
        services.storePage = storePage
        services.inAppEvents = SampleInAppEventsServices(events: events)
        // As if In-App Events had been read ahead: the preview shows what
        // Atlas last read.
        let store = SampleInAppEventsData.store()
        store.noteRead(events, for: DebugFixtures.AppID.lumen)
        return AnyView(DebugMainScene(services: services, section: .storePage, events: store))
    }
}
#endif
