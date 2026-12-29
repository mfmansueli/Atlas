//
//  NextUpDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The menu bar's list per app and the sidebar's badges (boards 97 and
/// 103, `-AtlasDebugScene <id>`), with canned items:
///
/// - `nu-menu` (canvas `c-menu`): the menu bar's menu, “Next up · 10 things”.
/// - `nu-mb-free` (`c-mb-free`): the menu on Free, the other apps as Pro.
/// - `nu-sidebar`: App Information's amber badge over the purple count,
///   and the version card's “4 answers left · Answer…”.
///
/// The Overview's own list is in `OverviewDebugScenes` (`ov-`).
enum NextUpDebugScenes {
    static let ids = ["nu-menu", "nu-mb-free", "nu-sidebar"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "nu-menu": AnyView(MenuBarDebugScene(note: false, snapshot: NextUpDebugData.menuSnapshot))
        case "nu-mb-free": AnyView(MenuBarDebugScene(note: false, snapshot: NextUpDebugData.freeMenuSnapshot))
        case "nu-sidebar": AnyView(NextUpSidebarDebugScene())
        default: nil
        }
    }
}
#endif
