//
//  OverviewSuggestEverythingStarter.swift
//  Atlas
//

import AppKit
import SwiftUI

/// Starts Suggest Everything from the Autopilot bar and the Autopilot menu
/// (`navigator.suggestEverything()`), reads what it covers, and ends it with
/// Claude Code's run. On the page itself, not on its card: the card isn't
/// there until a run starts, and what isn't there answers nothing.
struct OverviewSuggestEverythingStarter: ViewModifier {
    let app: StoreApp
    /// What Suggest Everything covers, read once an assistant is connected.
    @Binding var scope: SuggestEverythingScope?

    @Environment(AppSummaryStore.self) private var summaries
    @Environment(WorkspaceNavigator.self) private var navigator
    @Environment(MCPServerController.self) private var assistants
    @Environment(FieldSuggestionStore.self) private var suggestions
    @Environment(ClaudeCodeLauncher.self) private var launcher
    /// Every page's versions; nil in previews without the main window.
    @Environment(StoreVersionStore.self) private var versions: StoreVersionStore?

    private struct ScopeKey: Hashable {
        var appID: StoreApp.ID
        var isConnected: Bool
    }

    func body(content: Content) -> some View {
        content
            .task(id: ScopeKey(appID: app.id, isConnected: assistants.assistantStatus.isConnected)) {
                scope = nil
                await loadScope()
            }
            .task(id: navigator.requestsSuggestEverything) {
                guard navigator.requestsSuggestEverything else { return }
                navigator.requestsSuggestEverything = false
                suggestEverything()
            }
            .onChange(of: launched?.phase) { launchedRunChanged() }
    }

    static func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    /// Suggest Everything for this app, until Done.
    private var run: SuggestionRun? {
        guard let run = suggestions.run, run.appID == app.id else { return nil }
        return run
    }

    /// The Claude Code run started for the current Suggest Everything.
    private var launched: ClaudeCodeRun? {
        guard let run else { return nil }
        return launcher.latestRun(appID: app.id, purpose: .suggestEverything, since: run.startedAt)
    }

    private func loadScope() async {
        guard assistants.assistantStatus.isConnected, var workspace = assistants.workspace else { return }
        // For the person's button, not an assistant's tool: what the
        // sections just read will do, and opening the app asks it once.
        workspace.services = workspace.services.sharingReads
        let loaded = await SuggestEverythingScope.load(app: app, in: workspace)
        guard !Task.isCancelled else { return }
        scope = loaded
    }

    /// Copies the prompt and waits for the assistant (again, when it already
    /// waits). With an API key it generates on the Store Page; with nothing
    /// set up, setup opens and says why.
    private func suggestEverything() {
        guard !SampleGuide.stopsWriting() else { return }
        let status = assistants.assistantStatus
        guard case let .connected(client) = status else {
            if status.isReady {
                navigator.open(.storePage, intent: .askForSuggestions(.storePage))
            } else {
                navigator.setupStartsSuggestEverything = true
                navigator.isAssistantSetupPresented = true
            }
            return
        }
        if let run, run.phase == .waiting, run.client == client {
            // Started already: the popover shows that run.
            if launched == nil { Self.copy(run.prompt) }
        } else {
            let prompt = (scope ?? .fallback(app: app, versions: versions, summaries: summaries)).prompt
            suggestions.beginRun(appID: app.id, client: client, prompt: prompt)
            if launcher.mayStart {
                Task { await launch(prompt) }
            } else {
                Self.copy(prompt)
            }
        }
        Task { await loadScope() }
    }

    /// Starts Claude Code with `prompt`. With no folder chosen nothing was
    /// asked; if the helper went away, it's the paste after all.
    private func launch(_ prompt: String) async {
        guard await launcher.start(.suggestEverything, appID: app.id, appName: app.name, prompt: prompt) == nil else { return }
        if launcher.canStart {
            suggestions.dismissRun()
        } else {
            Self.copy(prompt)
        }
    }

    /// The run ended: one that never announced a plan goes away (a failure
    /// or refused steps stay for the popover to explain); one that did is
    /// over with what arrived.
    private func launchedRunChanged() {
        guard let run = suggestions.run, run.appID == app.id, let launched else { return }
        switch (launched.phase, run.phase) {
        case (.finished, .waiting) where launched.denials.isEmpty:
            suggestions.dismissRun()
            navigator.toast = WorkspaceToast(message: ToastMessage(text: String(localized: "\(run.client) finished without sending suggestions.")))
        case (.stopped, .waiting):
            suggestions.dismissRun()
        case (.finished, .running):
            suggestions.endRun(id: run.id)
        case (.stopped, .running):
            suggestions.stopRun()
        default:
            break
        }
    }
}
