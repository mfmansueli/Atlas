//
//  ScreenshotPushHooks.swift
//  Atlas
//

import SwiftUI

/// What Review & Push tells an open Screenshots view: reload when a push,
/// a discard or a restore saved the app's document (so the view never
/// saves over it), and open Captions for Show in Captions. And the other
/// way: a change made by hand re-plans the app, so it waits in Review &
/// Push and the toolbar's "N not pushed" counts it. So does a page that
/// opens with changes kept from before.
struct ScreenshotPushHooks: ViewModifier {
    let viewModel: ScreenshotsViewModel

    @Environment(PushController.self) private var push

    func body(content: Content) -> some View {
        content
            .task(id: push.screenshots.revisions[viewModel.app.id] ?? 0) {
                await reloadIfSavedElsewhere()
            }
            .task(id: viewModel.handRevision) {
                guard viewModel.handRevision > 0 else { return }
                await push.screenshots.loadPlan(for: viewModel.app)
            }
            // The set is compared with the App Store after the document is
            // read, so this waits for what it found, not for the document.
            .task(id: viewModel.hasHandChangesWaiting) {
                guard viewModel.hasHandChangesWaiting, viewModel.handRevision == 0,
                      push.screenshots.plans(for: [viewModel.app.id]).isEmpty else { return }
                await push.screenshots.loadPlan(for: viewModel.app)
            }
            .onChange(of: push.screenshots.captionsRequest, initial: true) {
                openCaptions()
            }
            .onChange(of: push.screenshots.restored, initial: true) {
                sayRestored()
            }
    }

    /// Reloads when the saved document, or what a restore queued, differs
    /// from what's shown.
    private func reloadIfSavedElsewhere() async {
        guard viewModel.isLoaded, !viewModel.isLoading, (push.screenshots.revisions[viewModel.app.id] ?? 0) > 0,
              let saved = try? await viewModel.services.document(for: viewModel.app, primaryLocale: viewModel.context.primaryLocale),
              saved != viewModel.document || viewModel.restoredShots.isOutOfDate else { return }
        await viewModel.load()
    }

    /// Restored: the page opens on the device, and says what waits.
    private func sayRestored() {
        guard let message = push.screenshots.consumeRestored(for: viewModel.app.id) else { return }
        viewModel.displayType = message.displayType
        viewModel.captionUndo = nil
        viewModel.captionToast = message.toast
    }

    private func openCaptions() {
        guard let request = push.screenshots.captionsRequest, request.appID == viewModel.app.id else { return }
        viewModel.displayType = request.cell.displayType
        viewModel.tab = .captions
        push.screenshots.consumeCaptionsRequest()
    }
}
