//
//  ScreenshotsSectionModel.swift
//  Atlas
//

import Foundation
import Observation

/// The Screenshots section (⌘3) of one app: reads the version Store Page
/// would show (the next one, else the live one) and keeps the
/// screenshots model on it, with the store texts the App Store preview
/// draws.
@MainActor
@Observable
final class ScreenshotsSectionModel {
    /// Kept while other sections show, so the section hands it the icon
    /// that arrives after it was made (`takeIcon`).
    private(set) var app: StoreApp
    let services: any StorePageServices
    private(set) var content: StorePageContent?
    private(set) var screenshots: ScreenshotsViewModel?
    private(set) var errorMessage: String?
    private(set) var isLoading = false
    /// Every page's versions, told what this reads.
    let versions: StoreVersionStore?

    init(app: StoreApp, services: any StorePageServices, versions: StoreVersionStore? = nil) {
        self.app = app
        self.services = services
        self.versions = versions
    }

    /// The app's icon once it's known, for the section and its screenshots
    /// model: both may have been made (or read ahead) before the sidebar
    /// found the icons, and would otherwise draw the app's letter.
    func takeIcon(_ icon: AppIcon?) {
        guard let icon else { return }
        if app.icon != icon { app.icon = icon }
        screenshots?.takeIcon(icon)
    }

    /// Another page read a newer version, or a newer state of this one.
    var isBehindVersions: Bool {
        guard let shown = content?.version, let context = versions?.context(for: app.id, platform: shown.platformOrIOS),
              let current = context.next.apple ?? context.live
        else { return false }
        return current.id != shown.id || current.state != shown.state
    }

    /// Reads the version's texts and IDs, then makes the screenshots model
    /// the first time, or moves it to another version, or reloads it.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await services.content(for: app, versionID: nil)
            content = loaded
            versions?.note(loaded, for: app.id)
            errorMessage = nil
            var context = ScreenshotsContext(content: loaded)
            await context.readPlatformLocalizations(in: loaded) { [app, services] id in
                try await services.content(for: app, versionID: id)
            }
            await context.readWatchApp { [app, services] id in
                try await services.hasWatchApp(for: app, versionID: id)
            }
            await context.readWatchOnly { [app, services] id in
                try await services.isWatchOnly(for: app, versionID: id)
            }
            if let screenshots {
                if context != screenshots.context {
                    await screenshots.update(context: context)
                } else if screenshots.isLoaded {
                    await screenshots.load()
                }
            } else {
                let screenshots = ScreenshotsViewModel(app: app, services: services.screenshots, context: context, versions: versions)
                screenshots.tab = services.screenshots.initialTab
                screenshots.showsLanguagePage = services.screenshots.opensLanguagePage
                self.screenshots = screenshots
            }
            screenshots?.studio.storeTexts = StudioStoreTexts(content: loaded)
            screenshots?.storeContent = loaded
        } catch {
            errorMessage = StorePageErrorReporter.message(for: error)
        }
    }
}
