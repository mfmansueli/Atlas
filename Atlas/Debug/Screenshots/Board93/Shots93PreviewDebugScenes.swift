//
//  Shots93PreviewDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Screenshots, boards 93A and 94, as DEBUG scenes (`-AtlasDebugScene <id>`).
/// Agent 4: Preview's sheet on Lumen Journal's iPhone page, with
/// `SampleStoreArtwork.live`:
///
/// - `sh93-pv`: English (U.S.), Now: the live header, the page, and the
///   live search artwork in "In search results".
/// - `sh93-pv-sug`: English (U.S.), Suggested: a new header waiting in
///   Review & Push (marked Not pushed) and the suggested captions.
/// - `sh93-pv-de`: German, Now: the live header and no search artwork, so
///   search shows screenshots 1–3.
/// - `sh93-pv-narrow`: German, Suggested, the longest words. A scene can't
///   size the window: launch it with `-AtlasDebugWindowSize 860x560` (and
///   `-AtlasDebugSnapshot`) to see the sheet fit the smallest window.
enum Shots93PreviewDebugScenes {
    static let ids: [String] = ["sh93-pv", "sh93-pv-sug", "sh93-pv-de", "sh93-pv-narrow"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        ScreenshotsDocumentCenter.shared.diskStore = nil
        LiveArtworkMemo.shared.forget(appID: DebugFixtures.AppID.lumen)
        let screenshots = SampleScreenshotsServices(documentCenter: ScreenshotsDocumentCenter.shared)
        screenshots.storeArtwork = SampleStoreArtwork.live
        screenshots.drawsPushedLiveSets = true
        screenshots.opensLanguagePage = true
        screenshots.opening = ScreenshotsSampleOpening { model in
            await open(id, model)
        }
        var storePage = SampleStorePageServices()
        storePage.screenshots = screenshots
        var services = WorkspaceServices.debug
        services.storePage = storePage
        return AnyView(DebugMainScene(services: services, section: .screenshots, pendingChanges: DebugWorkspace.pendingChanges))
    }

    @MainActor
    private static func open(_ id: String, _ model: ScreenshotsViewModel) async {
        let isGerman = id == "sh93-pv-de" || id == "sh93-pv-narrow"
        model.pageLocale = isGerman ? .german : .englishUS
        model.pageShowsAll = false
        model.viewState.kind = .screenshots
        model.viewState.device = .iPhone
        await model.loadLiveArtwork()
        switch id {
        case "sh93-pv-sug":
            await model.addStoreArtwork(
                SampleStoreArtwork.file(.header, locale: "en-US", name: "Lumen header v2.png"), place: .header, locale: "en-US"
            )
            model.captionToast = nil
            model.showsSuggestedCaptions = true
        case "sh93-pv-narrow":
            model.showsSuggestedCaptions = true
        default:
            model.showsSuggestedCaptions = false
        }
        model.viewState.isPreviewPresented = true
    }
}
#endif
