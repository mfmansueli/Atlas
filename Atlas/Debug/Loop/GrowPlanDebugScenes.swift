//
//  GrowPlanDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 99's grow plan on Lumen Journal's Overview (`-AtlasDebugScene
/// <id>`; canvas aliases in parentheses):
///
/// - `grow-plan` (`e`): the plan arrived, five steps by impact.
/// - `grow-plan-run` (`e-run`): Claude Code making it, at “Read Analytics”
///   (2 of 4), through the pretend helper.
/// - `grow-plan-partial` (`e-partial`): 1 done, 2 in Xcode (its change waits
///   for a build), 3 accepted, 4 dismissed, 5 still suggested.
/// - `grow-plan-error` (`e-err`): the run stopped before the plan, amber.
/// - `grow-plan-empty`: no plan yet: Make a Grow Plan.
/// - `grow-plan-bar` (`e-bar`): the open Autopilot bar's Plan of 3.
/// - `grow-plan-out` (`e-out`): Italy left out: step 3 is German.
enum GrowPlanDebugScenes {
    static let ids = ["grow-plan", "grow-plan-run", "grow-plan-partial", "grow-plan-error", "grow-plan-empty", "grow-plan-bar", "grow-plan-out"]

    /// The scenes with the pretend helper, so a run can start.
    static let helperIDs = ["grow-plan-run", "grow-plan-error", "grow-plan-empty"]

    static func runner(for id: String) -> DebugUnixScriptRunner {
        var runner = DebugUnixScriptRunner()
        runner.script = id == "grow-plan-error" ? GrowPlanDebugScripts.stopped : GrowPlanDebugScripts.working
        runner.helperExists = true
        return runner
    }

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        let store = GrowPlanStore.shared
        let changes = ChangeAppStore.shared
        switch id {
        case "grow-plan", "grow-plan-bar": store.set(LoopDebugData.plan())
        case "grow-plan-partial":
            store.set(LoopDebugData.plan(.partial))
            changes.insert(LoopDebugData.link(.waitingForBuild))
        case "grow-plan-out": store.set(LoopDebugData.plan(.italyLeftOut))
        default: break
        }
        let scene = DebugMainScene(section: .overview, suggestions: SuggestionsDebugData.store())
        return AnyView(scene.modifier(Apply(id: id)))
    }

    /// Starts the run, or opens the bar, as the scene appears.
    private struct Apply: ViewModifier {
        let id: String
        @Environment(ClaudeCodeLauncher.self) private var launcher

        func body(content: Content) -> some View {
            content.task { await apply() }
        }

        private func apply() async {
            let appID = LoopDebugData.appID
            switch id {
            case "grow-plan-run", "grow-plan-error":
                _ = await launcher.start(.growPlan, appID: appID, appName: LoopDebugData.appName, prompt: GrowPlanAskPrompt.text(app: LoopDebugData.appName))
            case "grow-plan-bar":
                AutopilotBarCenter.shared.debugSet(appID: appID)
                AssistantChatCenter.shared.debugSet(AssistantChat(), for: appID, isOpen: true)
            default:
                break
            }
        }
    }
}
#endif
