//
//  IdeasDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 121's DEBUG scenes (`-AtlasDebugScene <id>`): Ideas from Apple in
/// Check Words, on Lumen Journal 1.4's English keywords.
///
/// - `id-off`: Apple Ads isn't connected; `id-load`: the first words are on
///   their way.
/// - `id-on`: words, phrases and Lifestyle's list; `id-none`: Apple has no
///   words for Lumen; `id-limit`: Apple Ads asked for a pause after four.
/// - `id-near`: “prompts” added, so 4 characters are left; `id-room`: Make
///   Room… for “entries” over it; `id-swap`: swapped for “reflection”.
/// - `id-added`: “notebook” added, with its toast.
///
/// `-AtlasDebugIncreaseContrast YES` draws any of them in Increase Contrast.
enum IdeasDebugScenes {
    static let ids = ["id-off", "id-load", "id-on", "id-none", "id-limit", "id-near", "id-added", "id-room", "id-swap"]

    /// The launch's Apple Ads, connected in every scene but `id-off`.
    @MainActor
    static func appleAds(for id: String) -> AppleAdsStore {
        let ideas: DebugAppleAdsService.Ideas = switch id {
        case "id-load": .neverAnswers
        case "id-none": .none
        case "id-limit": .asksForPause
        default: .answers
        }
        return KeywordsDebugScenes.appleAds(isConnected: id != "id-off", service: DebugAppleAdsService(ideas: ideas))
    }

    /// One for the launch: a scene is made again on every render.
    @MainActor private static let writing = SampleReleaseState(.prepare)
    @MainActor private static let lookup = KeywordsSampleData.lookup()

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        var storePage = SampleStorePageServices(releaseState: writing)
        storePage.storeSearch = lookup
        storePage.englishTexts = [.subtitle: KeywordsSampleData.subtitle, .keywords: IdeasDebugData.keywords]
        storePage.opening = SampleStorePageServices.Opening { open($0, for: id) }
        var services = WorkspaceServices.debug
        services.storePage = storePage
        services.release = SampleReleaseServices(state: writing)
        let scene = SuggestionsDebugScenes.with(.connected, DebugMainScene(
            services: services, section: .storePage, suggestions: FieldSuggestionStore(), release: SampleReleaseData.store(.prepare)
        ))
        guard UserDefaults.standard.bool(forKey: "AtlasDebugIncreaseContrast") else { return scene }
        return AnyView(scene.environment(\._colorSchemeContrast, .increased))
    }

    /// Opens the tab, and does what the scene shows done.
    @MainActor
    private static func open(_ model: StorePageViewModel, for id: String) {
        KeywordsDebugScenes.dismissBuiltIn(model)
        var place = WordsPlace(locale: .englishUS, tab: .ideas)
        if id == "id-room" { place.sheet = .makeRoom(["entries"]) }
        model.openWords(place)
        switch id {
        case "id-near", "id-room":
            model.addKeyword("prompts", in: .englishUS)
            model.toast = nil
        case "id-added": model.addKeyword("notebook", in: .englishUS)
        case "id-swap":
            model.addKeyword("prompts", in: .englishUS)
            model.swapKeyword("reflection", for: ["entries"], in: .englishUS)
        default: break
        }
        KeywordsDebugScenes.dismissBuiltIn(model)
    }
}
#endif
