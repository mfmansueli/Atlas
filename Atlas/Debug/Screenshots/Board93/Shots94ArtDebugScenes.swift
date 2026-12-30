//
//  Shots94ArtDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Screenshots, board 94's Header and Search, as DEBUG scenes
/// (`-AtlasDebugScene <id>`), on Lumen Journal with
/// `SampleStoreArtwork.live` (English (U.S.), Japanese and Arabic have both;
/// German only a header; the rest none):
///
/// - `sh94-art`: English (U.S.), header and search live, Copy to Other
///   Languages….
/// - `sh94-art-de`: German: a header, search shows screenshots 1–3.
/// - `sh94-art-fr`: French: "No header", screenshots 1–3, Copy from
///   English (U.S.)….
/// - `sh94-art-copy`: the copy sheet from English (U.S.) with French,
///   Spanish (Spain), German and Italian checked.
/// - `sh94-art-done`: after copying them: New · not pushed (German's
///   header Replaced · not pushed) in "In every language", and the toast.
/// - `sh94-art-all`: All Languages on Header and Search: only "In every
///   language".
/// - `sh94-art-review`: Review & Push after the copy, a row per language.
enum Shots94ArtDebugScenes {
    static let ids: [String] = [
        "sh94-art", "sh94-art-de", "sh94-art-fr", "sh94-art-copy", "sh94-art-done", "sh94-art-all", "sh94-art-review",
    ]

    /// The languages the copy scenes check.
    static let copyLocales = ["fr-FR", "es-ES", "de-DE", "it"]

    /// Each scene built once: the app asks for its view again, and a second
    /// set of services would keep its own documents, so Review & Push (made
    /// with the first) wouldn't see what the page copied.
    @MainActor private static var built: [String: AnyView] = [:]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        if let view = built[id] { return view }
        let view = page(presentsReview: id == "sh94-art-review") { model in
            model.displayType = .iPhone
            await open(id, model)
        }
        built[id] = view
        return view
    }

    @MainActor
    private static func open(_ id: String, _ model: ScreenshotsViewModel) async {
        let locale: StoreLocale = switch id {
        case "sh94-art-de": .german
        case "sh94-art-fr": .french
        default: .englishUS
        }
        model.viewState.kind = .headerAndSearch
        model.pageLocale = locale
        model.pageShowsAll = id == "sh94-art-all"
        await model.loadLiveArtwork()
        switch id {
        case "sh94-art-copy":
            model.artworkCopy = draft(model)
        case "sh94-art-done", "sh94-art-review":
            await model.copyStoreArtwork(draft(model))
            if id == "sh94-art-review" { model.captionToast = nil }
        default:
            break
        }
    }

    /// From English (U.S.), with `copyLocales` checked and no other.
    @MainActor
    private static func draft(_ model: ScreenshotsViewModel) -> StoreArtworkCopyDraft {
        var draft = StoreArtworkCopyDraft.make(
            source: .englishUS, locales: model.pageLocales, shows: { model.storeArtworkShows($0, locale: $1) }
        )
        for language in draft.languages where language.isChecked != copyLocales.contains(language.id) {
            draft.toggle(language: language.id)
        }
        return draft
    }

    @MainActor
    private static func page(presentsReview: Bool, opening: @escaping @MainActor (ScreenshotsViewModel) async -> Void) -> AnyView {
        ScreenshotsDocumentCenter.shared.diskStore = nil
        LiveArtworkMemo.shared.forget(appID: DebugFixtures.AppID.lumen)
        let screenshots = SampleScreenshotsServices(documentCenter: ScreenshotsDocumentCenter.shared)
        screenshots.storeArtwork = SampleStoreArtwork.live
        screenshots.drawsPushedLiveSets = true
        screenshots.opening = ScreenshotsSampleOpening(opening)
        screenshots.opensLanguagePage = true
        var storePage = SampleStorePageServices()
        // Behind a simulated push, so the copies show in Review & Push.
        storePage.screenshots = DebugPushingScreenshotsServices(
            base: screenshots, push: DebugScreenshotPushServices(images: DebugScreenshotImages(fonts: screenshots.fonts))
        )
        var services = WorkspaceServices.debug
        services.storePage = storePage
        return AnyView(DebugMainScene(
            services: services, section: .screenshots, pendingChanges: DebugWorkspace.pendingChanges,
            presentedSheet: presentsReview ? .review : nil
        ))
    }
}
#endif
