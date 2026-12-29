//
//  OverviewSuggestEverythingSlot.swift
//  Atlas
//

import AppKit
import SwiftUI

/// Suggest Everything on the Overview: nothing until a run starts; then
/// what it covers while the assistant hasn't answered, and its progress
/// card until Done. The run starts from the Autopilot bar and the Autopilot
/// menu (`navigator.suggestEverything()`).
struct OverviewSuggestEverythingSlot: View {
    let app: StoreApp

    @Environment(AppSummaryStore.self) private var summaries
    @Environment(WorkspaceNavigator.self) private var navigator
    @Environment(MCPServerController.self) private var assistants
    @Environment(FieldSuggestionStore.self) private var suggestions
    @Environment(ClaudeCodeLauncher.self) private var launcher
    /// What Suggest Everything covers, read once an assistant is connected.
    @State private var scope: SuggestEverythingScope?

    var body: some View {
        Group {
            if let run {
                if run.phase == .waiting { waiting(run) } else { progress(run) }
            }
        }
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

    private struct ScopeKey: Hashable {
        var appID: StoreApp.ID
        var isConnected: Bool
    }

    // MARK: - Cards

    private func waiting(_ run: SuggestionRun) -> some View {
        Card {
            SuggestEverythingPopover(
                run: run, scope: currentScope, busyRequest: busyRequest,
                onCopyAgain: { Self.copy(run.prompt) },
                onCancel: {
                    suggestions.dismissRun()
                    if let launched, launched.isActive { launcher.stop(launched.id) }
                }
            )
        }
        .accessibilityIdentifier("everything.waiting")
    }

    @ViewBuilder
    private func progress(_ run: SuggestionRun) -> some View {
        SuggestionRunCard(
            run: run,
            toReviewCount: suggestions.toReview(in: run).count,
            onReview: review,
            onStop: {
                suggestions.stopRun()
                if let launched, launched.isActive { launcher.stop(launched.id) }
            },
            onDone: { suggestions.dismissRun() },
            onAcceptAll: { acceptAll(run) }
        )
        if let launched, launched.isActive || launched.failure != nil || !launched.denials.isEmpty {
            ClaudeCodeRunStatusView(run: launched)
        }
    }

    // MARK: - The run

    /// Suggest Everything for this app, from Suggest Everything… until Done.
    private var run: SuggestionRun? {
        guard let run = suggestions.run, run.appID == app.id else { return nil }
        return run
    }

    /// A per-page Ask for this app that's still sending.
    private var busyRequest: AssistantSuggestionRequest? {
        guard let request = suggestions.request, request.appID == app.id, request.isReceiving else { return nil }
        return request
    }

    private var currentScope: SuggestEverythingScope {
        scope ?? SuggestEverythingScope(appName: app.name, versionString: summaries.storePage[app.id]?.value?.versionString)
    }

    private func loadScope() async {
        guard assistants.assistantStatus.isConnected, let workspace = assistants.workspace else { return }
        let loaded = await SuggestEverythingScope.load(app: app, in: workspace)
        guard !Task.isCancelled else { return }
        scope = loaded
    }

    /// Copies the prompt and waits for the assistant (again, when it already
    /// waits). With an API key it generates on the Store Page; with nothing
    /// set up, setup opens and says why.
    private func suggestEverything() {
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
            let prompt = currentScope.prompt
            suggestions.beginRun(appID: app.id, client: client, prompt: prompt)
            if launcher.canStart {
                Task { await launch(prompt) }
            } else {
                Self.copy(prompt)
            }
        }
        Task { await loadScope() }
    }

    /// The Claude Code run started for the current Suggest Everything.
    private var launched: ClaudeCodeRun? {
        guard let run = suggestions.run, run.appID == app.id else { return nil }
        return launcher.latestRun(appID: app.id, purpose: .suggestEverything, since: run.startedAt)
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

    /// Review on a row of the progress card: the first language, page or
    /// device with suggestions.
    private func review(_ page: SuggestionPage) {
        if let information = page.appInformationPage {
            navigator.open(.appInformation, intent: .reviewPageSuggestions(information))
        } else {
            navigator.open(.storePage, intent: .reviewFieldSuggestions(.storePage))
        }
    }

    /// Accept All (n): every unreviewed suggestion from the run; the toast
    /// offers Undo.
    private func acceptAll(_ run: SuggestionRun) {
        guard let workspace = assistants.workspace else { return }
        let batch = suggestions.toReview(in: run)
        Task {
            let accepted = await SuggestionRunAcceptance.accept(batch, appID: run.appID, in: workspace, store: suggestions)
            guard accepted.count > 0 else { return }
            if let current = suggestions.run, current.id == run.id, suggestions.toReview(in: current).isEmpty {
                suggestions.dismissRun()
            }
            navigator.toast = .accepted(accepted.count, undo: accepted.undo)
        }
    }

    private static func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
