//
//  DesignSceneAliases.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Scene names the canvas uses for states Atlas already draws under
/// another DEBUG id, so `-AtlasDebugScene` takes the canvas's name too.
enum DesignSceneAliases {
    static let aliases = [
        // Settings: Connect goes through the sheet, whose step 2 lists the
        // same three steps the canvas draws under the row.
        "set-assistants-busy": "set-wiz-busy",
        // Help.
        "help-search-none": "help-none",
        // Welcome & menu bar.
        "checking": "connect-checking",
        "checking-done": "sync-done",
        "addkey-filled": "addkey",
        "addkey-err": "addkey-403",
        "mb-closed": "mb-note",
        "mb-working-closed": "mb-running",
        "mb-settings": "set-general",
        // Board 102: first run to a worthwhile first change.
        "h": "connect-found",
        "h-use": "connect-found-used",
        "h-check": "connect-found-check",
        "h-err": "connect-found-403",
        "h-none": "connect-none",
        "h-app": "free-app",
        "h-tour": "tour-6",
        // Board 101: Pricing → Results, trials and offers.
        "g": "pr-trials",
        "g-big": "pr-trials-big",
        "g-empty": "pr-trials-empty",
        "g-load": "pr-trials-load",
        "g-err": "pr-trials-err",
        // Board 74's empty states, drawn under their sections' ids.
        "es-ev": "ev-empty",
        "es-rv": "rv-empty",
        "es-an": "an-waiting",
        "es-rp": "review-empty",
        "es-pr": "pricing-nosubs",
        "es-find": "pr-prod-find-none",
        "es-pr-results": "pr-prod-results-none",
    ]

    /// The id Atlas knows the scene by.
    static func resolve(_ id: String) -> String {
        aliases[id] ?? AnalyticsLoopDebugScenes.aliases[id] ?? id
    }
}
#endif
