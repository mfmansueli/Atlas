//
//  ScreenshotsContext+Versions.swift
//  Atlas
//

import Foundation

extension ScreenshotsContext {
    /// What the app runs on by its versions alone, without reading its
    /// page: for the tools assistants call and the Autopilot bar. Whether
    /// it's only for Apple Watch is in the build (`readWatchOnly`), not
    /// here. Nil before any version was read.
    static func reading(_ versions: [StorePageVersion]) -> ScreenshotsContext? {
        guard let open = StorePageVersion.preferred(in: versions) else { return nil }
        var context = ScreenshotsContext(
            primaryLocale: .englishUS,
            version: ScreenshotsVersion(
                id: open.id, versionString: open.versionString, stateTitle: open.state.title, isEditable: open.state.takesScreenshots
            )
        )
        context.platform = open.platformOrIOS
        context.isMacVersion = open.platform == macPlatform
        context.hasMacVersion = versions.contains { $0.platform == macPlatform }
        context.hasVisionVersion = versions.contains { $0.platform == visionPlatform }
        return context
    }
}
