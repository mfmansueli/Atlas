//
//  WatchSizeDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Changing the Apple Watch size and going back, as DEBUG scenes
/// (`-AtlasDebugScene <id>`), named after board 118's. Lumen Journal as an
/// app only for Apple Watch, in English (U.S.), German and Japanese:
///
/// - `ws-size`: the Apple Watch size sheet, 396 × 484 in use.
/// - `ws-page`: the new size added in every language: the New size note.
/// - `ws-rp`: Review & Push with the new set in and the old one off.
/// - `ws-sent`: that push, sent.
/// - `ws-rs`: Restore previous screenshots, after the push.
/// - `ws-rse`: the same with changes that would be lost.
/// - `ws-done`, `ws-donew`: the page once it's queued; with `ws-donew`,
///   changes were dropped.
/// - `ws-rpb`: Review & Push with the old set going back.
/// - `ws-back`: that push, sent.
enum WatchSizeDebugScenes {
    static let ids = ["ws-size", "ws-page", "ws-rp", "ws-sent", "ws-rs", "ws-rse", "ws-done", "ws-donew", "ws-rpb", "ws-back"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "ws-size":
            scene(WatchSizeDebugData(isPushed: false, addsNewSize: false)) { $0.handSheet = .watchSize }
        case "ws-page":
            scene(WatchSizeDebugData(isPushed: false))
        case "ws-rp", "ws-sent":
            scene(WatchSizeDebugData(isPushed: false), sheet: .review, autoPush: id == "ws-sent")
        case "ws-rs", "ws-rse":
            scene(pushed(changes: id == "ws-rse"), sheet: .activity, opensRestore: true)
        case "ws-done", "ws-donew":
            scene(pushed(), restores: true) { model in
                model.captionToast = ToastMessage(text: ScreenshotRestoreText.queued(
                    WatchSizeDebugData.locales.count * WatchSizeDebugData.count, dropped: id == "ws-donew" ? 3 : 0
                ))
            }
        case "ws-rpb", "ws-back":
            scene(pushed(), restores: true, sheet: .review, autoPush: id == "ws-back")
        default:
            nil
        }
    }

    @MainActor
    private static func pushed(changes: Bool = false) -> WatchSizeDebugData {
        var data = WatchSizeDebugData(isPushed: true)
        if changes { data.change() }
        return data
    }

    @MainActor
    private static func scene(
        _ data: WatchSizeDebugData,
        restores: Bool = false,
        sheet: WorkspaceSheet? = nil,
        autoPush: Bool = false,
        opensRestore: Bool = false,
        opening: @escaping @MainActor (ScreenshotsViewModel) -> Void = { _ in }
    ) -> AnyView {
        let base = SampleScreenshotsServices(
            scenario: .noCaptures,
            opening: ScreenshotsSampleOpening { model in
                model.viewState.kind = .screenshots
                model.pageShowsAll = false
                opening(model)
            },
            documentCenter: ScreenshotsDocumentCenter()
        )
        let document = data.document
        base.documentChange = { $0 = document }
        let push = DebugScreenshotPushServices(
            live: data.live, images: DebugScreenshotImages(fonts: base.fonts), autoPush: autoPush,
            restoreOnOpen: opensRestore ? ScreenshotRestorePresentation(recordID: WatchSizeDebugData.recordID) : nil, backups: data.backups
        )
        push.liveFiles = data.liveFiles
        if restores { try? push.state.save(data.restoring, appID: WatchSizeDebugData.appID) }
        let screenshots = DebugPushingScreenshotsServices(base: base, push: push)
        screenshots.previewSets = []
        var storePage = SampleStorePageServices()
        storePage.screenshots = screenshots
        var services = WorkspaceServices.debug
        services.storePage = FamilyDebugStorePageServices(family: .watch, base: storePage, languages: WatchSizeDebugData.locales)
        return AnyView(DebugMainScene(
            services: services, section: .screenshots, pendingChanges: [], pushRecords: [WatchSizeDebugData.record], presentedSheet: sheet
        ))
    }
}
#endif
