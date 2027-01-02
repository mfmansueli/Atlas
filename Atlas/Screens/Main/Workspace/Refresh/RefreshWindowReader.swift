//
//  RefreshWindowReader.swift
//  Atlas
//

import Foundation

/// One Refresh's reads (README-DS §15): the app list, the version and its
/// builds, and the open section, side by side, each telling the navigator
/// when it's done and what went wrong. The other sections read when
/// they're next opened. After a push (`RefreshScope`) an open section that
/// shows nothing of it has nothing to wait for.
@MainActor
enum RefreshWindowReader {
    static func read(
        _ count: Int,
        navigator: WorkspaceNavigator,
        release: ReleaseViewModel?,
        appID: StoreApp.ID?,
        models: WorkspaceSectionModels,
        waits: AppleWaitCenter? = nil,
        loadApps: @escaping @MainActor (_ report: (RefreshProblem?) -> Void) async -> Void
    ) {
        Task {
            await loadApps { navigator.finishRefresh(.apps, problem: $0, refreshCount: count) }
        }
        Task {
            await release?.load()
            navigator.finishRefresh(.release, problem: release?.loadError.flatMap(RefreshProblem.make(for:)), refreshCount: count)
            // What Apple has and what's ready: it can take a while, and the
            // cards show without it.
            await release?.readReview(refreshCount: count)
        }
        guard navigator.refreshes(navigator.section, of: appID) else {
            navigator.finishRefresh(.section, refreshCount: count)
            return
        }
        Task {
            let section = navigator.section
            let message = await RefreshSectionWatch.wait(for: section, of: appID, in: models, refreshCount: count) {
                waits?.isWaiting(section) == true
            }
            navigator.finishRefresh(.section, problem: message.map(RefreshProblem.failed(text:)), refreshCount: count)
        }
    }

    /// The app list's part after a push: the list when a name may have
    /// changed, and the numbers the push changed. No push gives an app
    /// another icon.
    static func readChanged(
        _ scope: RefreshScope, library: AppListViewModel, summaries: AppSummaryStore, report: (RefreshProblem?) -> Void
    ) async {
        if scope.includesAppNames { await library.load() }
        report(scope.includesAppNames ? library.lastError.flatMap(RefreshProblem.make(for:)) : nil)
        await summaries.prefetch(library.apps)
    }
}
