//
//  StoreVersionDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 106's DEBUG scenes (`-AtlasDebugScene <id>`): Lumen Journal's
/// Store Page with its two versions in every stage of
/// `StoreVersionContext`, over the design's suggestions.
///
/// Nothing in App Store Connect after 1.3:
/// - `sp-live`: nothing written for 1.4, so it opens on On the App Store.
/// - `sp-next`: 1.4 started here, nothing changed yet.
/// - `sp-changed`: 1.4 started here with three texts changed, one of them
///   Claude Code's What's New.
/// - `sp-live-promo`: 1.3's Promotional Text edited, waiting in Review &
///   Push on its own.
/// - `sp-live-he`: On the App Store in Hebrew, which only 1.4 has.
///
/// 1.4 in App Store Connect:
/// - `sp-waiting`, `sp-review`: sent to Apple, and being reviewed.
/// - `sp-pending`, `sp-pending-apple`: approved, waiting for the person or
///   for Apple.
/// - `sp-refused`: approved, and Apple refuses the release.
/// - `sp-half-accepted`: accepted, with something else in the submission that
///   still needs a change.
/// - `sp-rejected`: rejected, so it can change again.
/// - `sp-out`: 1.4 on the App Store, day 3 of its phased release.
///
/// - `sp-platforms`: 1.4 on iOS, and a 2.1 of its own on the Mac.
/// - `sp-first`: 1.0, the first version ever: no tabs.
/// - `sp-loading`, `sp-error`: the first read never ends; it fails.
enum StoreVersionDebugScenes {
    static let ids = [
        "sp-live", "sp-next", "sp-changed", "sp-live-promo", "sp-live-he", "sp-waiting", "sp-review", "sp-pending", "sp-pending-apple",
        "sp-refused", "sp-half-accepted", "sp-rejected", "sp-out", "sp-platforms", "sp-first", "sp-loading", "sp-error",
    ]

    /// Where the versions are when a scene starts.
    static let phases: [String: SampleReleasePhase] = [
        "sp-live": .notStarted, "sp-next": .notStarted, "sp-changed": .notStarted, "sp-live-promo": .notStarted, "sp-live-he": .notStarted,
        "sp-waiting": .waiting, "sp-review": .review, "sp-pending": .pending, "sp-pending-apple": .processing, "sp-refused": .pending,
        "sp-half-accepted": .accepted, "sp-rejected": .rejected, "sp-out": .phased, "sp-platforms": .prepareWithMac, "sp-first": .first,
        "sp-loading": .notStarted, "sp-error": .notStarted,
    ]

    /// One for the launch: a scene is made again on every render, and the
    /// page and the release card have to follow the same version.
    @MainActor private static let states = phases.mapValues { SampleReleaseState($0) }

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard let phase = phases[id], let state = states[id] else { return nil }
        var storePage = SampleStorePageServices(releaseState: state)
        // 1.3 went out with its own; 1.4's were written before it was sent.
        if phase != .first { storePage.whatsNew = SampleReleaseData.whatsNew }
        switch id {
        case "sp-loading": storePage.delay = .seconds(24 * 60 * 60)
        case "sp-error": storePage.error = .server(statusCode: 503, detail: nil)
        default: storePage.opening = SampleStorePageServices.Opening { open($0, for: id) }
        }
        var services = WorkspaceServices.debug
        services.storePage = storePage
        var release = SampleReleaseServices(state: state)
        release.refusesWrites = id == "sp-refused"
        services.release = release
        return SuggestionsDebugScenes.with(.connected, DebugMainScene(
            services: services, section: .storePage, pendingChanges: [], suggestions: SuggestionsSampleData.store(),
            release: SampleReleaseData.store(phase)
        ))
    }

    /// What's written once the page has loaded.
    @MainActor
    private static func open(_ model: StorePageViewModel, for id: String) {
        switch id {
        case "sp-next": model.startNextVersion()
        case "sp-changed": change(model)
        case "sp-live-promo":
            model.edit(.promotionalText, in: .englishUS, to: promotionalText)
        case "sp-live-he":
            model.addLocale(.hebrew)
            model.edit(.name, in: .hebrew, to: "Lumen — יומן")
            model.tab = .live
        default: break
        }
    }

    /// 1.4's subtitle and promotional text written here, and its What's New
    /// from Claude Code.
    @MainActor
    private static func change(_ model: StorePageViewModel) {
        model.startNextVersion()
        model.edit(.subtitle, in: .englishUS, to: "Private diary, mood & prompts")
        model.edit(.promotionalText, in: .englishUS, to: promotionalText)
        if let whatsNew = model.shownSuggestion(.whatsNew, in: .englishUS) { model.acceptSuggestion(whatsNew) }
        model.toast = nil
    }

    private static let promotionalText = "Weekly reflections are here: your best moments, gathered on one calm page every Sunday."
}
#endif
