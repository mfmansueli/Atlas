//
//  ResultsDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 98's Results (`-AtlasDebugScene <id>`), the card as Alba's
/// Overview draws it, with canned readings in the board's words:
///
/// - `res-d` (canvas `d`): worse on day 12, a subtitle waiting for 1.2.2,
///   a price too early.
/// - `res-push` (`d-push`): the toast after a push, “Pushed 6 changes. 4
///   go live after 1.2.2’s review.”, Show in Activity.
/// - `res-final` (`d-final`): a final reading, day 28 of 28, Keep / Restore….
/// - `res-empty`, `res-load`, `res-err` (`d-empty`, `d-load`, `d-err`).
/// - `res-big` (`d-big`): Lumen's four, Better · Worse · Same · Too early.
/// - `res-det` (`d-det`): a result's details, the comparison dashed.
/// - `res-restore` (`d-restore`): Restore…'s confirmation (level 3).
/// - `res-notif` (`d-notif`): the first, final and price notifications.
enum ResultsDebugScenes {
    static let ids = ["res-d", "res-push", "res-final", "res-empty", "res-load", "res-err", "res-big", "res-det", "res-restore", "res-notif"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        return AnyView(ResultsDebugScene(id: id))
    }
}
#endif
