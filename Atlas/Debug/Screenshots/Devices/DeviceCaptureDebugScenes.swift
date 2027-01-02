//
//  DeviceCaptureDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 117 (README-DS §32), importing captures for Apple Watch and Apple
/// Vision Pro, as DEBUG scenes (`-AtlasDebugScene <id>`), on Lumen Journal:
///
/// - `ic-w`, `ic-v`: the Captures page before the first one, on Apple
///   Watch and on Apple Vision Pro.
/// - `ic-wok`, `ic-vok`: the sheet with every file recognized.
/// - `ic-vbad`: two of four have the wrong size.
/// - `ic-wbad`: none fits.
/// - `ic-mix`: Apple Watch files of two sizes; German and Japanese use the
///   first.
/// - `ic-wdone`: five screenshots added in English (U.S.), with the toast.
/// - `ic-vdone`: what Atlas made of four captures, before Use.
enum DeviceCaptureDebugScenes {
    static let ids = ["ic-w", "ic-v", "ic-wok", "ic-vok", "ic-vbad", "ic-wbad", "ic-mix", "ic-wdone", "ic-vdone"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "ic-w": watch { _ in }
        case "ic-v": vision(captions: 3) { _ in }
        case "ic-wok": watch { $0.present(watchFiles) }
        case "ic-wbad": watch { model in
                let half = PixelSize(width: 211, height: 257)
                model.present([
                    DeviceCaptureDebugFiles.watch("focus.png", slot: 0, size: half),
                    DeviceCaptureDebugFiles.watch("timer.png", slot: 1, size: half),
                ])
            }
        case "ic-mix": watch { model in
                let series7 = PixelSize(width: 396, height: 484)
                model.present(watchFiles + (0..<3).map { DeviceCaptureDebugFiles.watch("series-7-\($0 + 1).png", slot: $0 + 1, size: series7) })
            }
        case "ic-wdone": watch { model in
                model.present(watchFiles)
                await model.continueImport()
            }
        case "ic-vok": vision(captions: 3) { $0.present(visionFiles) }
        case "ic-vbad": vision(captions: 1) { model in
                model.present([
                    DeviceCaptureDebugFiles.vision("low-tide.png", slot: 0),
                    DeviceCaptureDebugFiles.vision("dusk.png", slot: 1, size: PixelSize(width: 1920, height: 1080)),
                    DeviceCaptureDebugFiles.vision("pine-wood.png", slot: 2, size: PixelSize(width: 2732, height: 2048)),
                    DeviceCaptureDebugFiles.vision("night-lake.png", slot: 3),
                ])
            }
        case "ic-vdone": vision(captions: 3) { model in
                model.present(visionFiles)
                await model.continueImport()
            }
        default: nil
        }
    }

    @MainActor private static var watchFiles: [ScreenshotHandChosenFile] {
        ["focus.png", "timer.png", "tap.png", "today.png", "done.png"].enumerated().map { DeviceCaptureDebugFiles.watch($0.element, slot: $0.offset) }
    }

    @MainActor private static var visionFiles: [ScreenshotHandChosenFile] {
        ["low-tide.png", "dusk.png", "pine-wood.png", "night-lake.png"].enumerated()
            .map { DeviceCaptureDebugFiles.vision($0.element, slot: $0.offset) }
    }

    /// Nothing in English (U.S.) yet; German and Japanese have five of 422 ×
    /// 514 each.
    @MainActor
    private static func watch(then: @escaping @MainActor (DeviceCapturesViewModel) async -> Void) -> AnyView {
        scene(family: .watch, document: nil, live: DeviceSetDebugScene.watchLive(in: ["de-DE", "ja"]), then: then)
    }

    /// No captures yet, and the first captions written, with a template.
    @MainActor
    private static func vision(captions count: Int, then: @escaping @MainActor (DeviceCapturesViewModel) async -> Void) -> AnyView {
        let data = ScreenshotsSampleData.self
        var document = ScreenshotsDocument.empty(primary: data.primary)
        document.history = data.history
        for (slot, headline) in ["Step into a quiet place", "Choose the light", "Hear only the trees"].prefix(count).enumerated() {
            document.captions.setCaption(ScreenshotCaption(headline: headline, provenance: .written), locale: data.primary, slot: slot)
        }
        return scene(family: .vision, document: document, live: LiveScreenshots(), then: then)
    }

    @MainActor
    private static func scene(
        family: AppScreenshotFamily, document: ScreenshotsDocument?, live: LiveScreenshots,
        then: @escaping @MainActor (DeviceCapturesViewModel) async -> Void
    ) -> AnyView {
        DeviceSetDebugScene.view(family: family, document: document, live: live, opensLanguagePage: false) { model in
            model.viewState.kind = .screenshots
            model.pageShowsAll = false
            model.tab = .captures
            await then(model.deviceCaptures)
        }
    }
}
#endif
