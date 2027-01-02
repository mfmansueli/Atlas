//
//  FamilyDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Screenshots of an app that isn't on iPhone, as DEBUG scenes
/// (`-AtlasDebugScene <id>`): Lumen Journal as an app only for Mac, Apple
/// Vision Pro or Apple Watch. Each opens where the page opens by itself, so
/// the device on screen is the one Atlas chose.
///
/// - `shots-mac-only`, `shots-vision-only`, `shots-watch-only`: the page
///   with the device's own screenshots from the template, nothing live.
/// - `shots-mac-only-empty`, `shots-vision-only-empty`,
///   `shots-watch-only-empty`: nothing captured and nothing live: the amber
///   banner.
/// - `shots-mac-only-sets`, `shots-vision-only-sets`,
///   `shots-watch-only-sets`: the languages table.
/// - `shots-mac-only-nocaptures`, `shots-vision-only-nocaptures`,
///   `shots-watch-only-nocaptures`: the Sets tab without captures, and on
///   Apple Vision Pro and Apple Watch their own Captures page.
/// - `shots-watch-only-series7`: three live 396 × 484 screenshots (Series 7
///   to 9) in English (U.S.) and German, added by hand, and no template.
enum FamilyDebugScenes {
    private static let families: [(name: String, family: AppScreenshotFamily)] = [("mac", .mac), ("vision", .vision), ("watch", .watch)]
    private static let states = ["", "-empty", "-sets", "-nocaptures"]

    static let ids: [String] = families.flatMap { item in states.map { "shots-\(item.name)-only\($0)" } } + ["shots-watch-only-series7"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id), let family = families.first(where: { id.hasPrefix("shots-\($0.name)-only") })?.family else { return nil }
        let isEmpty = id.hasSuffix("-empty") || id.hasSuffix("-nocaptures") || id.hasSuffix("-series7")
        let showsTable = id.hasSuffix("-sets") || id.hasSuffix("-nocaptures")
        let screenshots = SampleScreenshotsServices(
            scenario: isEmpty ? .noCaptures : .everyDevice,
            opening: ScreenshotsSampleOpening { model in
                model.viewState.kind = .screenshots
                model.pageShowsAll = false
            },
            documentCenter: ScreenshotsDocumentCenter()
        )
        screenshots.opensLanguagePage = !showsTable
        screenshots.live = id.hasSuffix("-series7") ? series7 : LiveScreenshots()
        if !isEmpty { screenshots.documentChange = { keep(family.mainDisplay, in: &$0) } }
        var storePage = SampleStorePageServices()
        storePage.screenshots = screenshots
        var services = WorkspaceServices.debug
        services.storePage = FamilyDebugStorePageServices(family: family, base: storePage)
        return AnyView(DebugMainScene(services: services, section: .screenshots, pendingChanges: []))
    }

    /// The sample document with captures on `display` only, and nothing
    /// pushed yet.
    private static func keep(_ display: ScreenshotDisplayType, in document: inout ScreenshotsDocument) {
        if display == .mac { SampleEveryDevice.addMac(to: &document, locales: ScreenshotsSampleData.scope) }
        document.captures = CaptureIndex(captures: document.captures.captures.filter { $0.displayType == display })
        document.pushed = []
        document.proposals = []
    }

    /// An Apple Watch set of Series 7's size, as App Store Connect reports it.
    private static var series7: LiveScreenshots {
        LiveScreenshots(screenshotSets: ["en-US", "de-DE"].map { locale in
            LiveScreenshotSet(
                id: "set|\(locale)|series7", locale: locale, displayType: .watch,
                screenshots: (0..<3).map { slot in
                    LiveScreenshot(
                        id: "watch|\(locale)|\(slot)", fileName: "Watch-\(slot + 1).png", checksum: "series7-\(locale)-\(slot)",
                        pixelSize: PixelSize(width: 396, height: 484)
                    )
                },
                watchType: .series7
            )
        })
    }
}
#endif
