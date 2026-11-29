//
//  NextUpDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 97's Next up (`-AtlasDebugScene <id>`), the card as the top of
/// Alba's Overview draws it, with canned items in the board's words:
///
/// - `nu-c` (canvas `c`): 8 things, the first blocks App Review, Show 2 More.
/// - `nu-more` (`c-more`): 10 things, Show 4 More.
/// - `nu-load` (`c-load`): “Reading Alba from Apple…”, a grey skeleton.
/// - `nu-empty` (`c-empty`): “Nothing needs you”.
/// - `nu-err` (`c-err`): Apple didn't answer; the list from 14:32 stays.
/// - `nu-free` (`c-free`): on Free, the footer names Pro.
/// - `nu-menu` (`c-menu`): the menu bar's menu, “Next up · 10 things”.
/// - `nu-mb-free` (`c-mb-free`): the menu on Free, the other apps as Pro.
/// - `nu-sidebar`: App Information's amber badge over the purple count,
///   and the version card's “4 answers left · Answer…”.
enum NextUpDebugScenes {
    static let ids = ["nu-c", "nu-more", "nu-load", "nu-empty", "nu-err", "nu-free", "nu-menu", "nu-mb-free", "nu-sidebar"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        switch id {
        case "nu-menu": return AnyView(MenuBarDebugScene(note: false, snapshot: NextUpDebugData.menuSnapshot))
        case "nu-mb-free": return AnyView(MenuBarDebugScene(note: false, snapshot: NextUpDebugData.freeMenuSnapshot))
        case "nu-sidebar": return AnyView(NextUpSidebarDebugScene())
        default: return AnyView(NextUpDebugScene(id: id))
        }
    }
}
#endif
