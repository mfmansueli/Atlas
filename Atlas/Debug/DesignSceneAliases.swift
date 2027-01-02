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
        // Board 119: the template gallery of an Apple Vision Pro app.
        "ic-vgl": "gl-vision",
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
        // Board 99: the grow plan, now the order of the Overview's list.
        "e": "ov-plan",
        "e-run": "ov-plan-run",
        "e-partial": "ov-plan-done",
        "e-err": "ov-plan-err",
        "e-bar": "ov-bar",
        // Board 111: Check Words, as the redesigned Store Page opens it.
        "nv-words": "kw-pub",
        "nv-words-ads": "kw-sug",
        // Board 113: Connect goes on to the same screens.
        "connect-2": "co-pick",
        // Board 105: the new Overview.
        "o-a": "ov-a",
        "o-a-part": "ov-part",
        "o-a-ready": "ov-ready",
        "o-a-build": "ov-build",
        "o-a-review": "ov-review",
        "o-a-rejected": "ov-rejected",
        "o-a-fixes": "ov-fixes",
        "o-a-approved": "ov-approved",
        "o-a-live": "ov-live",
        "o-a-new": "ov-new",
        "o-a-load": "ov-load",
        "o-a-err": "ov-err",
        "o-q": "ov-q",
        "o-qs": "ov-q-check",
        "o-url": "ov-link",
        // Board 107: Submit, in the clickable app.
        "nv-submit": "su-ready",
        "nv-submit-ask": "su-enc",
        "nv-submit-nover": "su-nover",
        // Board 100: Change the App….
        "f": "change-app",
        "f-run": "change-app-run",
        "f-diff": "change-app-diff",
        "f-wait": "change-app-wait",
        "f-ready": "change-app-ready",
        "f-unlinked": "change-app-unlinked",
        "f-fail": "change-app-fail",
        // Board 74's empty states, drawn under their sections' ids.
        "es-ev": "ev-empty",
        "es-rv": "rv-empty",
        "es-an": "an-waiting",
        "es-rp": "review-empty",
        "es-pr": "pricing-nosubs",
        "es-find": "pr-prod-find-none",
        "es-pr-results": "pr-prod-results-none",
        // Board 109: campaign links, in the clickable app.
        "nv-links": "lk-first",
        "nv-links-list": "lk-list",
    ]

    /// The id Atlas knows the scene by.
    static func resolve(_ id: String) -> String {
        aliases[id] ?? AnalyticsLoopDebugScenes.aliases[id] ?? id
    }
}
#endif
