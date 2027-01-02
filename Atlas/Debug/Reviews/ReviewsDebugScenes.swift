//
//  ReviewsDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The Reviews section's DEBUG scenes (`-AtlasDebugScene <id>`), one
/// per state on the design's board 38. "Today" is Nov 16, 2026.
///
/// - `rv`: Needs a Reply, each review translated with its suggested reply;
///   `rv-all`: every review; `rv-orig`: the Japanese review as written;
///   `rv-edit`: its suggested reply being edited; `rv-sent`: the German
///   reply just sent; `rv-bulk`: Reply to All about iCloud sync.
/// - `rv-free`: the Free plan (replies by hand, the groups locked).
/// - `rv-s`: the sidebar hidden, for the minimum window.
/// - `rv-none`: an assistant hasn't suggested anything yet; `rv-empty`: no
///   reviews; `rv-error`, `rv-loading`, `rv-refused` (Apple refuses a
///   reply) and `rv-download` (Japanese has to be downloaded to translate).
/// - Apple's own summary of the reviews: `rv-summary`, the country with the
///   most reviews; `rv-summary-de`, Germany chosen, translated;
///   `rv-summary-orig`, as written; `rv-summary-free`, on Free.
/// - Apple's model (board 113): `rv-apple`, replies and groups it wrote;
///   `rv-apple-wait`, macOS still preparing it; `rv-apple-lang`, two
///   languages it doesn't write.
enum ReviewsDebugScenes {
    typealias AppIDs = DebugFixtures.AppID
    typealias Data = SampleReviewsData

    static let ids = [
        "rv", "rv-all", "rv-orig", "rv-edit", "rv-sent", "rv-bulk", "rv-free", "rv-s", "rv-none", "rv-empty", "rv-error", "rv-loading",
        "rv-refused", "rv-download", "rv-apple", "rv-apple-wait", "rv-apple-lang",
        "rv-summary", "rv-summary-de", "rv-summary-orig", "rv-summary-free",
    ]

    /// The Japanese reply as the person changed it, with the monthly price.
    static let editedDraft = "あたたかいレビューをありがとうございます。月額プラン（¥600）もご用意しています。「設定」→「Lumen Plus」からお選びいただけます。"

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "rv": return scene()
        case "rv-all": return scene(launch: ReviewsDebugLaunch(filter: .all))
        case "rv-orig": return scene(launch: ReviewsDebugLaunch(originals: ["r-jp1"]))
        case "rv-edit": return scene(launch: ReviewsDebugLaunch(editing: "r-jp1", draft: editedDraft))
        case "rv-sent": return scene(launch: ReviewsDebugLaunch(sent: ["r-de1"]))
        case "rv-bulk": return scene(launch: ReviewsDebugLaunch(bulkTheme: "sync"))
        case "rv-free": return scene(isFree: true)
        case "rv-s":
            NavigationDebugLaunch.hidesSidebar = true
            return scene()
        default: return stateScene(id)
        }
    }

    @MainActor
    private static func stateScene(_ id: String) -> AnyView? {
        switch id {
        case "rv-none":
            var archive = Data.archive
            archive.suggestions = [:]
            archive.themes = []
            return scene(store: Data.store(archive: archive))
        case "rv-empty":
            return scene(store: Data.store(archive: ReviewsArchive(fetchedAt: Data.today)))
        case "rv-error":
            return scene(store: emptyStore, services: SampleReviewsServices(error: .server(statusCode: 500, detail: "The reviews couldn’t be read.")))
        case "rv-loading":
            return scene(store: emptyStore, services: SampleReviewsServices(neverFinishes: true))
        case "rv-summary": return summaryScene()
        case "rv-summary-de": return summaryScene(launch: ReviewsDebugLaunch(territory: "DE"))
        case "rv-summary-orig": return summaryScene(launch: ReviewsDebugLaunch(territory: "DE", originals: ["summary-de"]))
        case "rv-summary-free": return summaryScene(isFree: true)
        case "rv-apple":
            return scene(store: Data.store(archive: Data.archive.written(by: AppleModelSource.client)))
        case "rv-apple-wait", "rv-apple-lang":
            var archive = Data.archive
            archive.suggestions = [:]
            archive.themes = []
            return scene(store: Data.store(archive: archive))
        case "rv-refused":
            return scene(services: SampleReviewsServices(refusesReplies: true))
        case "rv-download":
            var archive = Data.archive
            archive.translations = archive.translations.filter { id, _ in archive.review(id: id)?.languageCode != "ja" }
            return scene(store: Data.store(archive: archive), services: SampleReviewsServices(translator: SampleReviewTranslator(needsDownload: ["ja"])))
        default:
            return nil
        }
    }

    /// Lumen's reviews with what Apple says of them.
    @MainActor
    private static func summaryScene(launch: ReviewsDebugLaunch = ReviewsDebugLaunch(), isFree: Bool = false) -> AnyView {
        scene(
            store: Data.store(archive: Data.archiveWithSummaries), services: SampleReviewsServices(hasAppleSummaries: true), launch: launch, isFree: isFree
        )
    }

    /// Nothing read yet, so the section asks its services.
    @MainActor
    private static var emptyStore: ReviewsStore {
        let store = ReviewsStore()
        store.now = { Data.today }
        return store
    }

    @MainActor
    static func scene(
        store: ReviewsStore? = nil,
        services reviews: SampleReviewsServices = SampleReviewsServices(),
        launch: ReviewsDebugLaunch = ReviewsDebugLaunch(),
        isFree: Bool = false
    ) -> AnyView {
        var services = WorkspaceServices.debug
        services.reviews = reviews
        ReviewsDebugLaunch.pending = launch
        return AnyView(DebugMainScene(services: services, selectedAppID: AppIDs.lumen, section: .reviews, reviews: store ?? Data.store(), isFree: isFree))
    }
}
#endif
