//
//  ReviewRiskFollowing.swift
//  Atlas
//

import SwiftUI

/// Has a window follow its apps' App Review risks (`ReviewRiskFollower`),
/// over the window's own services and queue, and gives its pages the
/// follower to check with.
struct ReviewRiskFollowing: ViewModifier {
    let library: AppListViewModel
    let navigator: WorkspaceNavigator
    let sectionModels: WorkspaceSectionModels
    let services: WorkspaceServices

    @State private var follower = ReviewRiskFollower()

    @Environment(ChangeQueue.self) private var changes
    /// Nil in previews without the app's.
    @Environment(StoreVersionStore.self) private var versions: StoreVersionStore?
    @Environment(PushController.self) private var push
    @Environment(ClaudeCodeLauncher.self) private var launcher

    func body(content: Content) -> some View {
        content
            .environment(follower)
            .onAppear { follower.window = ReviewRiskFollower.Window(library: library, navigator: navigator, push: push, loader: loader) }
            .task { await follower.follow() }
    }

    private var loader: ReviewRiskFactsLoader {
        ReviewRiskFactsLoader(
            // Product pages as the section read them, while that's fresh.
            services: services.keepingProductPages { [sectionModels, navigator] in
                sectionModels.freshProductPages($0, refreshCount: navigator.refreshCount)
            },
            changes: changes, versions: versions, apps: { [library] in library.apps }, launcher: launcher
        )
    }
}
