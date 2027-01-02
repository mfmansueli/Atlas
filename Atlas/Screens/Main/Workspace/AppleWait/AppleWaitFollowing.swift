//
//  AppleWaitFollowing.swift
//  Atlas
//

import SwiftUI

/// What the window and the sections' wait for Apple tell each other
/// (README-DS §35): which section is on screen, whose reads go first, and,
/// when the wait is long, that the Refresh it holds stops turning.
struct AppleWaitFollowing: ViewModifier {
    /// Nil with made-up data.
    let waits: AppleWaitCenter?

    @Environment(WorkspaceNavigator.self) private var navigator

    func body(content: Content) -> some View {
        content
            .onAppear {
                let navigator = navigator
                waits?.shownSection = { [weak navigator] in navigator?.section }
            }
            .onChange(of: isHeldForLong) { _, isHeld in
                if isHeld { navigator.pauseRefresh() }
            }
            #if DEBUG
            .task {
                guard AppleWaitDebugLaunch.refreshes else { return }
                AppleWaitDebugLaunch.refreshes = false
                // After the window's first read.
                try? await Task.sleep(for: .seconds(1))
                navigator.refresh()
            }
            #endif
    }

    private var isHeldForLong: Bool {
        navigator.refreshState.isRefreshing && waits?.visible[navigator.section]?.isLong == true
    }
}
