//
//  ScreenshotReviewLoader.swift
//  Atlas
//

import SwiftUI

/// Plans the apps in scope whenever review opens, the scope changes,
/// Refresh (⌘R) runs, or a new language's page joins or leaves the queue
/// (its images go with it). The main window attaches its account to screenshot
/// pushing (`MainView.configurePush`).
struct ScreenshotReviewLoader: ViewModifier {
    let viewModel: ReviewPushViewModel

    @Environment(WorkspaceNavigator.self) private var navigator

    func body(content: Content) -> some View {
        content
            .task(id: "\(viewModel.scope)|\(navigator.refreshCount)|\(viewModel.screenshots.workspace?.teamName ?? "")") {
                await load()
            }
            .onChange(of: viewModel.pagesForImages) {
                Task { await load() }
            }
    }

    private func load() async {
        guard viewModel.push.phase == .idle, viewModel.screenshots.run == nil else { return }
        await viewModel.loadScreenshotPlans(refreshCount: navigator.refreshCount)
    }
}
