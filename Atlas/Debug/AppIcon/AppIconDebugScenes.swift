//
//  AppIconDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The app icon's DEBUG scene (`-AtlasDebugScene <id>`):
///
/// - `icon-final`: the icon drawn from `AtlasMarkGeometry`
///   (`AtlasIconPreview`) at 26, 64, 256 and 1024 pt, light and dark,
///   beside the icon the build compiled from `Atlas.icon`
///   (`AppIconFinalScene`).
enum AppIconDebugScenes {
    static let ids = ["icon-final"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "icon-final": AnyView(AppIconFinalScene())
        default: nil
        }
    }
}
#endif
