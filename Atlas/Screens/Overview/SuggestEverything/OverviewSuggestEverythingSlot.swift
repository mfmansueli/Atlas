//
//  OverviewSuggestEverythingSlot.swift
//  Atlas
//

import SwiftUI

/// Suggest Everything on the Overview: nothing until a run starts; then
/// what it covers while the assistant hasn't answered, and its progress
/// card until Done. `OverviewSuggestEverythingStarter` starts the run.
struct OverviewSuggestEverythingSlot: View {
    let app: StoreApp
    /// What Suggest Everything covers, once it's read.
    let scope: SuggestEverythingScope?

    @Environment(AppSummaryStore.self) private var summaries
    @Environment(WorkspaceNavigator.self) private var navigator
    @Environment(MCPServerController.self) private var assistants
    @Environment(FieldSuggestionStore.self) private var suggestions
    @Environment(ClaudeCodeLauncher.self) private var launcher
    /// Every page's versions; nil in previews without the main window.
    @Environment(StoreVersionStore.self) private var versions: StoreVersionStore?

    var body: some View {
        if let run {
            if run.phase == .waiting { waiting(run) } else { progress(run) }
        }
    }

    // MARK: - Cards

    private func waiting(_ run: SuggestionRun) -> some View {
        Card {
            SuggestEverythingPopover(
                run: run, scope: scope ?? .fallback(app: app, versions: versions, summaries: summaries), busyRequest: busyRequest,
                onCopyAgain: { OverviewSuggestEverythingStarter.copy(run.prompt) },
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

    /// The Claude Code run started for the current Suggest Everything.
    private var launched: ClaudeCodeRun? {
        guard let run = suggestions.run, run.appID == app.id else { return nil }
        return launcher.latestRun(appID: app.id, purpose: .suggestEverything, since: run.startedAt)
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
}
