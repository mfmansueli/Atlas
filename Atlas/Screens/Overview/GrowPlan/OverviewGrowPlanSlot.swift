//
//  OverviewGrowPlanSlot.swift
//  Atlas
//

import SwiftUI

/// Overview's grow plan, above Next up (board 99): the card for the app's
/// plan and its latest run, or, before the first plan, a short card that
/// starts one, shown once an assistant can be asked.
struct OverviewGrowPlanSlot: View {
    let app: StoreApp

    @Environment(WorkspaceNavigator.self) private var navigator
    @Environment(ClaudeCodeLauncher.self) private var launcher
    @Environment(MCPServerController.self) private var assistants
    @Environment(ChangeQueue.self) private var changes
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var store: GrowPlanStore { .shared }

    var body: some View {
        let plan = store.plan(for: app.id)
        let state = GrowPlanRunState.make(plan: plan, run: launcher.latestRun(appID: app.id, purpose: .growPlan), appName: app.name)
        if state != .empty || canAsk {
            GrowPlanCard(appName: app.name, plan: plan, state: state, follows: coordinator.follows(for: plan, changes: changes), actions: coordinator.actions)
        }
    }

    private var canAsk: Bool {
        launcher.canStart || assistants.assistantStatus.isConnected
    }

    private var coordinator: GrowPlanCoordinator {
        GrowPlanCoordinator(
            app: app, navigator: navigator, launcher: launcher,
            client: assistants.sessions.first?.displayName ?? MCPClientKind.claudeCode.title, reduceMotion: reduceMotion
        )
    }
}
