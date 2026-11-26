//
//  ScreenshotsMakeRequest.swift
//  Atlas
//

import Foundation

/// The row's AI button (board 93A): Make Screenshots… on Screenshots, Make
/// Artwork… on Header and Search. Either is the Autopilot bar's request
/// (`WorkspaceAutopilotAction`), sent the way the bar sends it.
enum ScreenshotsMakeRequest {
    static func action(for kind: ScreenshotsKind) -> WorkspaceAutopilotAction {
        switch kind {
        case .screenshots: .makeScreenshots
        case .headerAndSearch: .makeArtwork
        }
    }

    static func title(for kind: ScreenshotsKind) -> String {
        switch kind {
        case .screenshots: String(localized: "Make Screenshots…", comment: "kind:button · Screenshots' row, starts Autopilot")
        case .headerAndSearch: String(localized: "Make Artwork…", comment: "kind:button · Screenshots' Header and Search row, starts Autopilot")
        }
    }

    static func tooltip(for kind: ScreenshotsKind) -> String {
        switch kind {
        case .screenshots:
            String(
                localized: "Autopilot captures the app on each device and writes the captions, in every language",
                comment: "kind:tooltip · Make Screenshots… on Screenshots' row"
            )
        case .headerAndSearch:
            String(
                localized: "Autopilot makes a header and search results artwork with Claude Design, in this language",
                comment: "kind:tooltip · Make Artwork… on Screenshots' Header and Search row"
            )
        }
    }
}
