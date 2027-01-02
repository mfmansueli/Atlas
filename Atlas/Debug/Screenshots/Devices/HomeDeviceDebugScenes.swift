//
//  HomeDeviceDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 115 (README-DS §30), the Screenshots page of an app without an
/// iPhone or iPad version, as DEBUG scenes (`-AtlasDebugScene <id>`), on
/// Lumen Journal:
///
/// - `ho-mac`: Mac, five screenshots on the App Store and a caption
///   suggested for the second.
/// - `ho-acc`: the same after accepting it: the second isn't pushed, and
///   the toast.
/// - `ho-watch`: Apple Watch, five screenshots of 422 × 514 in three
///   languages.
/// - `ho-vis`: Apple Vision Pro, four screenshots.
enum HomeDeviceDebugScenes {
    static let ids = ["ho-mac", "ho-acc", "ho-watch", "ho-vis"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "ho-mac": mac { _ in }
        case "ho-acc": mac { model in
                guard let caption = model.proposedCaptions(in: model.currentPageLocale).first else { return }
                await model.acceptCaption(caption)
            }
        case "ho-watch":
            DeviceSetDebugScene.view(
                family: .watch, document: nil, live: DeviceSetDebugScene.watchLive(in: ["en-US", "de-DE", "ja"]), opensLanguagePage: true
            ) { open($0) }
        case "ho-vis": vision
        default: nil
        }
    }

    @MainActor
    private static func open(_ model: ScreenshotsViewModel) {
        model.viewState.kind = .screenshots
        model.pageShowsAll = false
    }

    @MainActor
    private static func mac(then: @escaping @MainActor (ScreenshotsViewModel) async -> Void) -> AnyView {
        let data = ScreenshotsSampleData.self
        var document = ScreenshotsSampleDocuments.document(for: .standard)
        document.captures = CaptureIndex()
        document.proposals = []
        SampleEveryDevice.addMac(to: &document, locales: data.scope)
        var pushed = DeviceSetDebugScene.pushed(document, family: .mac)
        pushed.document.proposals = [.captions(
            id: "ho-mac-caption", client: "Claude Code", receivedAt: data.date(month: 10, day: 27, hour: 10, minute: 42),
            title: "Shorter caption", reason: "Fits on one line, here and in German.",
            items: [CaptionProposalItem(locale: data.primary, slot: 1, headline: "Your week in one window")]
        )]
        return DeviceSetDebugScene.view(family: .mac, document: pushed.document, live: pushed.live, opensLanguagePage: true) { model in
            open(model)
            await then(model)
        }
    }

    @MainActor
    private static var vision: AnyView {
        let data = ScreenshotsSampleData.self
        var document = ScreenshotsSampleDocuments.document(for: .standard)
        document.captures = CaptureIndex()
        document.proposals = []
        document.setScreens((0..<4).map { DeviceScreen(name: data.slotNames[$0], captionSlot: $0) }, on: .visionPro)
        for locale in data.scope {
            for slot in 0..<4 {
                document.captures.add(data.capture(locale: locale, display: .visionPro, slot: slot, pixelSize: SampleEveryDevice.visionCaptureSize))
            }
        }
        let pushed = DeviceSetDebugScene.pushed(document, family: .vision)
        return DeviceSetDebugScene.view(family: .vision, document: pushed.document, live: pushed.live, opensLanguagePage: true) { open($0) }
    }
}
#endif
