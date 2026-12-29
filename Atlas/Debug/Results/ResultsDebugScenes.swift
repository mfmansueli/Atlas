//
//  ResultsDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// What's left of board 98 outside Analytics → After Changes
/// (`-AtlasDebugScene <id>`), with canned readings:
///
/// - `res-restore` (canvas `d-restore`): Restore…'s confirmation (level 3).
/// - `res-notif` (`d-notif`): the first, final and price notifications.
enum ResultsDebugScenes {
    static let ids = ["res-restore", "res-notif"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        return AnyView(ResultsDebugScene(id: id))
    }
}
#endif
