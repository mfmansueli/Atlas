//
//  Shots94DeviceDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Screenshots, boards 93A and 94, as DEBUG scenes (`-AtlasDebugScene <id>`):
/// the device menu, Sizes, the grid and empty devices, on Lumen Journal's
/// page in its primary language unless said.
///
/// - `sh94-dev-menu`: iPhone 6.9″, the device menu closed (a system menu
///   can't be opened by a scene; click it).
/// - `sh94-dev-sizes`: iPhone 6.9″ with the Sizes popover open.
/// - `sh94-dev-ipad`, `sh94-dev-mac`: iPad 13″; Mac (the app has a macOS
///   version).
/// - `sh94-dev-vision`: Apple Vision Pro without screenshots: the amber
///   banner.
/// - `sh94-dev-duo-out`: iPhone Duo's outer display without screenshots:
///   the neutral banner.
/// - `sh94-dev-duo-in`: iPhone Duo's inner display with 3 new files.
/// - `sh94-dev-watch`, `sh94-dev-watch-sizes`: Apple Watch in German, 3
///   screenshots of 422 × 514 in English (U.S.) and 2 in German; with the
///   Sizes popover ("Lumen Journal uses 422 × 514 · Ultra 3 and Ultra 4").
/// - `sh94-dev-wrong-size`: Add Screenshots on iPhone with a file that fits
///   and one of the wrong size, refused with the sizes iPhone takes.
/// - `sh94-dev-watch-mismatch`: Add Screenshots on Apple Watch in German
///   with a 416 × 496 file while the other languages use 422 × 514.
enum Shots94DeviceDebugScenes {
    static let ids: [String] = [
        "sh94-dev-menu", "sh94-dev-sizes", "sh94-dev-ipad", "sh94-dev-mac", "sh94-dev-vision", "sh94-dev-duo-out",
        "sh94-dev-duo-in", "sh94-dev-watch", "sh94-dev-watch-sizes", "sh94-dev-wrong-size", "sh94-dev-watch-mismatch",
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        ScreenshotDeviceSizesButton.debugOpensSizes = id.hasSuffix("-sizes")
        return scene { model in
            model.viewState.kind = .screenshots
            model.pageShowsAll = false
            await open(id, model)
            model.captionToast = nil
        }
    }

    @MainActor
    private static func open(_ id: String, _ model: ScreenshotsViewModel) async {
        switch id {
        case "sh94-dev-ipad":
            model.viewState.device = .iPad
        case "sh94-dev-mac":
            await change(model) { $0.hasMacVersion = true }
            model.viewState.device = .mac
        case "sh94-dev-vision":
            await change(model) { $0.hasVisionVersion = true }
            model.viewState.device = .visionPro
        case "sh94-dev-duo-out":
            model.viewState.device = .iPhoneDuoOuter
        case "sh94-dev-duo-in":
            model.viewState.device = .iPhoneDuoInner
            await model.addHand((1...3).map { file("Duo inner \($0).png", size: duoInner, hue: $0) }, scope: .one)
        case "sh94-dev-watch", "sh94-dev-watch-sizes":
            await watch(model)
        case "sh94-dev-wrong-size":
            model.viewState.device = .iPhone
            model.handSheet = .add([ScreenshotsHandDebugFiles.fitting("Lumen-06.png", hue: 1), ScreenshotsHandDebugFiles.wrongSize()])
        case "sh94-dev-watch-mismatch":
            await watch(model)
            model.handSheet = .add([file("Watch Series 10.png", size: PixelSize(width: 416, height: 496), hue: 3)])
        default:
            model.viewState.device = .iPhone
        }
    }

    private static let duoInner = PixelSize(width: 2007, height: 2853)
    private static let watchUltra = PixelSize(width: 422, height: 514)

    /// The app has a watch app: 3 screenshots in English (U.S.) and 2 in
    /// German, all 422 × 514; German open.
    @MainActor
    private static func watch(_ model: ScreenshotsViewModel) async {
        await change(model) { $0.hasWatchApp = true }
        model.viewState.device = .watch
        model.pageLocale = model.context.primaryLocale
        await model.addHand((1...3).map { file("Watch \($0).png", size: watchUltra, hue: $0) }, scope: .one)
        model.pageLocale = StoreLocaleCatalog.locale(code: "de-DE")
        await model.addHand((1...2).map { file("Watch de \($0).png", size: watchUltra, hue: $0 + 1) }, scope: .one)
    }

    @MainActor
    private static func change(_ model: ScreenshotsViewModel, _ edit: (inout ScreenshotsContext) -> Void) async {
        var context = model.context
        edit(&context)
        await model.update(context: context)
    }

    private static func file(_ name: String, size: PixelSize, hue: Int) -> ScreenshotHandChosenFile {
        let colors: [(CGFloat, CGFloat, CGFloat)] = [(0.89, 0.33, 0.24), (0.18, 0.56, 0.48), (0.35, 0.28, 0.84), (0.85, 0.6, 0)]
        let color = colors[hue % colors.count]
        return ScreenshotHandChosenFile(fileName: name, data: ScreenshotsHandDebugFiles.png(size, red: color.0, green: color.1, blue: color.2))
    }

    @MainActor
    private static func scene(opening: @escaping @MainActor (ScreenshotsViewModel) async -> Void) -> AnyView {
        let center = ScreenshotsDocumentCenter.shared
        center.diskStore = nil
        let screenshots = SampleScreenshotsServices(opening: ScreenshotsSampleOpening(opening), documentCenter: center)
        screenshots.opensLanguagePage = true
        var storePage = SampleStorePageServices()
        storePage.screenshots = screenshots
        var services = WorkspaceServices.debug
        services.storePage = storePage
        return AnyView(DebugMainScene(services: services, section: .screenshots, pendingChanges: DebugWorkspace.pendingChanges))
    }
}
#endif
