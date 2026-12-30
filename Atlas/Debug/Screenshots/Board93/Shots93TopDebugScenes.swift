//
//  Shots93TopDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Screenshots, boards 93A and 94, as DEBUG scenes (`-AtlasDebugScene <id>`).
/// Agent 1: the top, the language strip and the controls row, on Lumen
/// Journal's language page, with two English captions suggested besides
/// the sample's three German ones:
///
/// - `sh93-top`: English open: "5 suggestions · about 3 min", Accept 2 in
///   English and Accept All Languages, the strip with English open.
/// - `sh93-de`: German open: Accept 3 in German; the strip scrolls to it.
/// - `sh93-all`: the All Languages card open, no Accept n in….
/// - `sh93-narrow`: as `sh93-top`, for an 860 × 560 window: Make
///   Screenshots… and Preview show their icon only.
/// - `sh93-art-row`: Header and Search: Make Artwork…, no device menu,
///   no Manage.
enum Shots93TopDebugScenes {
    static let ids: [String] = ["sh93-top", "sh93-de", "sh93-all", "sh93-narrow", "sh93-art-row"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        return scene { model in
            await suggestEnglish(model)
            model.displayType = .iPhone
            switch id {
            case "sh93-de":
                model.pageLocale = StoreLocaleCatalog.locale(code: "de-DE")
            case "sh93-all":
                model.pageShowsAll = true
            case "sh93-art-row":
                await model.loadLiveArtwork()
                model.viewState.kind = .headerAndSearch
            default:
                model.pageLocale = StoreLocaleCatalog.locale(code: "en-US")
            }
        }
    }

    /// Claude Code's shorter English captions for screenshots 2 and 4.
    @MainActor
    private static func suggestEnglish(_ model: ScreenshotsViewModel) async {
        guard var document = model.document, !document.proposals.contains(where: { $0.id == "p93en" }) else { return }
        document.proposals.append(.captions(
            id: "p93en", client: ScreenshotsSampleData.assistant, receivedAt: ScreenshotsSampleData.today(10, 44),
            title: "Shorter English captions",
            reason: "Two English captions wrap to three lines on iPhone. The shorter ones fit on two and keep the meaning.",
            items: [
                CaptionProposalItem(locale: "en-US", slot: 1, headline: "A line a day"),
                CaptionProposalItem(locale: "en-US", slot: 3, headline: "Your week at a glance"),
            ]
        ))
        await model.commit(document)
    }

    @MainActor
    private static func scene(opening: @escaping @MainActor (ScreenshotsViewModel) async -> Void) -> AnyView {
        let center = ScreenshotsDocumentCenter.shared
        center.diskStore = nil
        LiveArtworkMemo.shared.forget(appID: DebugFixtures.AppID.lumen)
        let screenshots = SampleScreenshotsServices(opening: ScreenshotsSampleOpening(opening), documentCenter: center)
        screenshots.storeArtwork = SampleStoreArtwork.live
        screenshots.opensLanguagePage = true
        var storePage = SampleStorePageServices()
        storePage.screenshots = screenshots
        var services = WorkspaceServices.debug
        services.storePage = storePage
        return AnyView(DebugMainScene(services: services, section: .screenshots, pendingChanges: DebugWorkspace.pendingChanges))
    }
}
#endif
