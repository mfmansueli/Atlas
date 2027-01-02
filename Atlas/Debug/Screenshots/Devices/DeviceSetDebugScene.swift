//
//  DeviceSetDebugScene.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Lumen Journal's Screenshots as an app for one device, for the scenes of
/// boards 115 and 117: its document and what's live, made for the scene.
@MainActor
enum DeviceSetDebugScene {
    /// `document` nil: nothing captured yet.
    static func view(
        family: AppScreenshotFamily, document: ScreenshotsDocument?, live: LiveScreenshots, opensLanguagePage: Bool,
        opening: @escaping @MainActor (ScreenshotsViewModel) async -> Void
    ) -> AnyView {
        let screenshots = SampleScreenshotsServices(
            scenario: .noCaptures, opening: ScreenshotsSampleOpening(opening), documentCenter: ScreenshotsDocumentCenter()
        )
        screenshots.opensLanguagePage = opensLanguagePage
        screenshots.live = live
        if let document { screenshots.documentChange = { $0 = document } }
        var storePage = SampleStorePageServices()
        storePage.screenshots = screenshots
        var services = WorkspaceServices.debug
        services.storePage = FamilyDebugStorePageServices(family: family, base: storePage)
        return AnyView(DebugMainScene(services: services, section: .screenshots, pendingChanges: []))
    }

    /// The document with every render on `family`'s device pushed, and the
    /// live sets that says.
    static func pushed(_ document: ScreenshotsDocument, family: AppScreenshotFamily) -> (document: ScreenshotsDocument, live: LiveScreenshots) {
        let data = ScreenshotsSampleData.self
        var document = document
        guard let primary = StoreLocaleCatalog.locale(code: data.primary) else { return (document, LiveScreenshots()) }
        let matrix = ScreenshotMatrixBuilder().build(ScreenshotsSnapshot(
            document: document, live: LiveScreenshots(), primaryLocale: primary, locales: StoreLocaleCatalog.all,
            version: ScreenshotsVersion(id: nil, versionString: "1.4", stateTitle: "", isEditable: true),
            fonts: SampleScreenshotsServices().fonts, family: family
        ))
        let display = family.mainDisplay
        let size = family.mainDevice.spec.mainSize
        var sets: [LiveScreenshotSet] = []
        document.pushed = []
        for locale in matrix.localizedLocales {
            let shots = matrix.row(locale: locale, displayType: display).compactMap { cell -> LiveScreenshot? in
                guard let job = cell.image.renderJob else { return nil }
                let checksum = "pushed-\(locale)-\(cell.key.slot)"
                document.pushed.append(PushedRender(cell: cell.key, renderKey: job.key, checksum: checksum, date: data.liveDate))
                return LiveScreenshot(id: "pushed|\(locale)|\(cell.key.slot)", fileName: "", checksum: checksum, pixelSize: size)
            }
            sets.append(LiveScreenshotSet(id: "set|\(locale)|pushed", locale: locale, displayType: display, screenshots: shots))
        }
        return (document, LiveScreenshots(screenshotSets: sets))
    }

    /// Five 422 × 514 Apple Watch screenshots in each language, as App Store
    /// Connect reports them.
    static func watchLive(in locales: [String]) -> LiveScreenshots {
        LiveScreenshots(screenshotSets: locales.map { locale in
            LiveScreenshotSet(
                id: "set|\(locale)|watch", locale: locale, displayType: .watch,
                screenshots: (0..<5).map { slot in
                    LiveScreenshot(
                        id: "watch|\(locale)|\(slot)", fileName: "", checksum: "watch-\(locale)-\(slot)",
                        pixelSize: DeviceSpec.watch.mainSize
                    )
                }
            )
        })
    }
}
#endif
