//
//  GrowPlanCoordinator.swift
//  Atlas
//

import Foundation

/// What the grow plan's buttons do in the workspace (board 99), the same on
/// Overview and in the Autopilot bar: Make a Grow Plan asks Claude Code
/// (or copies the request), a step's Accept, Dismiss and Undo decide it,
/// Answer… opens where it's answered, and Change the App… opens its sheet.
@MainActor
struct GrowPlanCoordinator {
    let app: StoreApp
    let navigator: WorkspaceNavigator
    let launcher: ClaudeCodeLauncher
    var client = MCPClientKind.claudeCode.title
    var reduceMotion = false
    var store = GrowPlanStore.shared
    var changeApp = ChangeAppStore.shared
    var askCenter = AssistantAskCenter.shared

    var actions: GrowPlanCardActions {
        GrowPlanCardActions(
            start: { start() },
            step: { step, action in perform(action, on: step) },
            acceptPlan: { store.acceptAll(appID: app.id) },
            dismissPlan: { store.dismissPlan(appID: app.id) }
        )
    }

    /// Make a Grow Plan, as the Autopilot bar's chip asks it.
    func start() {
        let ask = GrowPlanAskPrompt.ask(app: app.name)
        switch AssistantAskStarter.start(ask, app: app, client: client, launcher: launcher, askCenter: askCenter, reduceMotion: reduceMotion) {
        case .sent: break
        case .copied: navigator.toast = WorkspaceToast(message: ToastMessage(text: AssistantAskStarter.copiedText(client: client)))
        case .busy: navigator.toast = WorkspaceToast(message: ToastMessage(text: AssistantAsk.busyTitle(client: client)))
        }
    }

    func perform(_ action: GrowPlanStepAction, on step: GrowPlanStep) {
        switch action {
        case .accept: store.accept(step.id, appID: app.id)
        case .dismiss: store.dismiss(step.id, appID: app.id)
        case .undo: store.undo(step.id, appID: app.id)
        case .answer:
            store.accept(step.id, appID: app.id)
            if step.area == .release {
                navigator.isSubmitPresented = true
            } else {
                navigator.open(step.area.section ?? .overview, appID: app.id)
            }
        case .changeApp:
            store.accept(step.id, appID: app.id)
            changeApp.present(.step(step, app: app))
        case .showChange:
            if let link = changeApp.link(forStep: step.id, appID: app.id) { changeApp.present(linkID: link.id) }
        }
    }

    /// What each accepted step waits on: its change in Xcode, or its
    /// section's changes in Review & Push.
    func follows(for plan: GrowPlan?, changes: ChangeQueue) -> [GrowPlanStep.ID: GrowPlanStepFollow] {
        guard let plan else { return [:] }
        let waiting = Set(changes.changes(for: app.id).map(\.section))
        var follows: [GrowPlanStep.ID: GrowPlanStepFollow] = [:]
        for step in plan.steps {
            let link = step.area == .app ? changeApp.link(forStep: step.id, appID: app.id) : nil
            let inSection = step.area.section.map(waiting.contains) ?? false
            if let follow = GrowPlanStepFollow.make(step, link: link, waitingInSection: inSection) { follows[step.id] = follow }
        }
        return follows
    }
}
