//
//  BuildIconAttributes.swift
//  Atlas
//

import Foundation

/// An icon App Store Connect extracted from a build's binary
/// (`buildIcons`). Its type says which part of the build it belongs to.
struct BuildIconAttributes: Decodable, Sendable {
    /// The watch app's App Store icon: the build has an Apple Watch app.
    static let watchAppStore = "WATCH_APP_STORE"

    /// Icons the app can switch to: the ones a page test may show.
    static let alternateExperiment = "ALTERNATE_EXPERIMENT"

    /// `APP_STORE`, `MESSAGES_APP_STORE`, `WATCH_APP_STORE`,
    /// `TV_OS_HOME_SCREEN`, `TV_OS_TOP_SHELF` or `ALTERNATE_EXPERIMENT`.
    var iconType: String?
    /// The icon's name in the app's asset catalog, e.g. "AppIcon-Warm".
    var name: String?
    /// Where Apple serves it.
    var iconAsset: BuildIconAssetAttributes.IconAsset?
}
