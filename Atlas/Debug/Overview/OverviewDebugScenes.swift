//
//  OverviewDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 105's Overview (`-AtlasDebugScene <id>`), the real page over
/// canned services, for Lumen Journal 1.4:
///
/// - `ov-a`: 4 questions for Apple, 2 things it may reject, the numbers and
///   the lower list; `ov-a-row` with a risk open, `ov-a-later` with a row of
///   the lower list open, `ov-part` after 2 answers, `ov-risks` with
///   only risks left, `ov-ready`, `ov-build` without a build,
///   `ov-build-refused` with one Apple couldn't process, its row open,
///   `ov-build-processing` with one Apple isn't done with.
/// - `ov-waiting`, `ov-review`, `ov-accepted`, `ov-rejected`, `ov-fixes`,
///   `ov-approved`, `ov-approved-apple`, `ov-phased`, `ov-paused`,
///   `ov-live`: after submitting. `ov-due`: on the App Store with the two
///   age rating answers Apple wants by January 12; `ov-due-past`, after it.
/// - `ov-plan`, `ov-plan-done`, `ov-plan-run`, `ov-plan-err`, `ov-bar`: the
///   grow plan's order, under way, being made, stopped, and in the bar.
/// - `ov-new`: the first days' numbers; `ov-quiet`: nothing to do;
///   `ov-free`: on Free; `ov-crash`: the new version crashes more.
/// - `ov-load`, `ov-err`, `ov-err-first`: being read; Apple didn't answer,
///   with and without something from before.
/// - `ov-q`, `ov-q-check`, `ov-link`, `ov-message`: the sheets.
enum OverviewDebugScenes {
    static let ids = [
        "ov-a", "ov-a-row", "ov-a-later", "ov-part", "ov-risks", "ov-ready", "ov-build", "ov-build-refused", "ov-build-processing",
        "ov-waiting", "ov-review", "ov-accepted", "ov-rejected", "ov-fixes", "ov-approved", "ov-approved-apple", "ov-phased", "ov-paused", "ov-live",
        "ov-due", "ov-due-past",
        "ov-plan", "ov-plan-done", "ov-plan-run", "ov-plan-err", "ov-bar",
        "ov-new", "ov-quiet", "ov-free", "ov-crash", "ov-load", "ov-err", "ov-err-first",
        "ov-q", "ov-q-check", "ov-link", "ov-message",
    ]

    /// The scenes with the pretend helper, so a run can start.
    static let helperIDs = ["ov-plan-run", "ov-plan-err", "ov-rejected", "ov-message"]

    static func runner(for id: String) -> DebugUnixScriptRunner {
        var runner = DebugUnixScriptRunner()
        runner.script = id == "ov-plan-err" ? GrowPlanDebugScripts.stopped : GrowPlanDebugScripts.working
        runner.helperExists = true
        return runner
    }

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        return AnyView(OverviewDebugScene(id: id))
    }
}
#endif
