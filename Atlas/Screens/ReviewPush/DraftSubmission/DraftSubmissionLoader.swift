//
//  DraftSubmissionLoader.swift
//  Atlas
//

import SwiftUI

/// Looks for what's in a draft submission when Review & Push opens, when
/// something else is queued and after Refresh (⌘R).
struct DraftSubmissionLoader: ViewModifier {
    let viewModel: ReviewPushViewModel

    @Environment(WorkspaceNavigator.self) private var navigator

    func body(content: Content) -> some View {
        content.task(id: Key(refreshCount: navigator.refreshCount, checks: viewModel.draftChecks)) {
            await viewModel.checkDrafts()
        }
    }

    private struct Key: Hashable {
        var refreshCount: Int
        var checks: [DraftSubmissionCheck]
    }
}
