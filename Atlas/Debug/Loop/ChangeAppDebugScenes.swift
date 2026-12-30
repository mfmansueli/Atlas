//
//  ChangeAppDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 100's Change the App… on Lumen Journal's Overview
/// (`-AtlasDebugScene <id>`; canvas aliases in parentheses), its grow plan's
/// step 2 asking for it:
///
/// - `change-app` (`f`): the sheet before it starts: Start on a Branch.
/// - `change-app-run` (`f-run`): Claude Code changing OnboardingView.swift
///   (2 of 4), through the pretend helper.
/// - `change-app-diff` (`f-diff`): 3 files changed on atlas/free-week, next:
///   upload a build in Xcode.
/// - `change-app-wait` (`f-wait`): the sheet closed; the plan's step waits
///   for a build (In Xcode).
/// - `change-app-ready` (`f-ready`): build 45 includes the fix; the sheet
///   says Submit 1.4 for Review….
/// - `change-app-unlinked` (`f-unlinked`): no project linked yet: Link
///   Lumen's Xcode Project, with the one Atlas found.
/// - `change-app-fail` (`f-fail`): the build failed after the change, amber,
///   Try Again.
enum ChangeAppDebugScenes {
    static let ids = [
        "change-app", "change-app-run", "change-app-diff", "change-app-wait", "change-app-ready", "change-app-unlinked", "change-app-fail",
    ]

    /// The scenes whose app has its project folder linked.
    static var linkedIDs: [String] { ids.filter { $0 != "change-app-unlinked" } }

    /// The scenes with the pretend helper, so a run can start.
    static let helperIDs = ["change-app", "change-app-run", "change-app-fail"]

    static func runner(for _: String) -> DebugUnixScriptRunner {
        var runner = DebugUnixScriptRunner()
        runner.script = GrowPlanDebugScripts.changing
        runner.helperExists = true
        return runner
    }

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        let plans = GrowPlanStore.shared
        let store = ChangeAppStore.shared
        var plan = LoopDebugData.plan()
        plan.steps[1].decision = .accepted
        plans.set(plan)
        let request = LoopDebugData.request
        switch id {
        case "change-app-diff": store.insert(LoopDebugData.link(.changed))
        case "change-app-wait": store.insert(LoopDebugData.link(.waitingForBuild))
        case "change-app-ready": store.insert(LoopDebugData.link(.buildReady))
        case "change-app-fail": store.insert(LoopDebugData.link(.failed))
        case "change-app-unlinked": ChangeAppSheet.debugFoundProject = LoopDebugData.foundProject
        default: break
        }
        if id != "change-app-wait", id != "change-app-run" {
            store.presented = ChangeAppPresentation(request: request, linkID: store.link(forStep: "step-2", appID: LoopDebugData.appID)?.id)
        }
        let scene = DebugMainScene(section: .overview, suggestions: SuggestionsSampleData.store())
        return AnyView(scene.modifier(Apply(id: id)))
    }

    /// `change-app-run`: starts the run on its branch as the scene appears.
    private struct Apply: ViewModifier {
        let id: String
        @Environment(ClaudeCodeLauncher.self) private var launcher

        func body(content: Content) -> some View {
            content.task {
                guard id == "change-app-run" else { return }
                let store = ChangeAppStore.shared
                let link = ChangeAppStarter.start(
                    LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main", store: store, launcher: launcher, copy: { _ in }
                )
                store.presented = ChangeAppPresentation(request: link.request, linkID: link.id)
            }
        }
    }
}
#endif
