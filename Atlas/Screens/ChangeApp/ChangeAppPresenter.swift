//
//  ChangeAppPresenter.swift
//  Atlas
//

import SwiftUI

/// The workspace's part of Change the App… (board 100): its sheet, the
/// toast when a run ends while the sheet is closed (“Atlas tells you when
/// it's done”), and the build watch: while a change waits for its build,
/// Atlas reads the app's builds every 5 minutes and marks the first one
/// uploaded after the change.
struct ChangeAppPresenter: ViewModifier {
    let app: StoreApp
    let release: any ReleaseServices
    var store: ChangeAppStore = .shared

    @Environment(WorkspaceNavigator.self) private var navigator

    func body(content: Content) -> some View {
        content
            .sheet(item: presented) { presentation in
                ChangeAppSheet(presentation: presentation, store: store)
            }
            .onChange(of: phases) { old, new in
                announce(from: old, to: new)
            }
            .task(id: WatchKey(appID: app.id, waiting: store.waiting(appID: app.id).map(\.id))) {
                await watchBuilds()
            }
    }

    private var presented: Binding<ChangeAppPresentation?> {
        Binding {
            store.presented.flatMap { $0.request.appID == app.id ? $0 : nil }
        } set: {
            store.presented = $0
        }
    }

    /// Each change of this app and where it stands.
    private var phases: [ChangeAppLink.ID: ChangeAppPhase] {
        Dictionary(uniqueKeysWithValues: store.links(appID: app.id).map { ($0.id, $0.phase) })
    }

    /// A run that ended while its sheet was closed says so in a toast.
    private func announce(from old: [ChangeAppLink.ID: ChangeAppPhase], to new: [ChangeAppLink.ID: ChangeAppPhase]) {
        for (id, phase) in new where old[id] == .running && (phase == .changed || phase == .failed) {
            guard store.presented?.linkID != id, let link = store.link(id) else { continue }
            let text = phase == .changed
                ? String(localized: "The change is on \(link.branch). Upload a build in Xcode next.", comment: "kind:toast · Change the App… done")
                : String(localized: "The change on \(link.branch) didn’t finish.", comment: "kind:toast · Change the App… failed")
            navigator.toast = WorkspaceToast(
                message: ToastMessage(text: text, actionTitle: String(localized: "Show Changes", comment: "kind:button · a toast")),
                action: .showAppChange(id)
            )
        }
    }

    /// Reads the builds of the version being prepared while some change
    /// waits for one; stops once none does.
    private func watchBuilds() async {
        while !Task.isCancelled, !store.waiting(appID: app.id).isEmpty {
            if let status = try? await release.status(for: app, platform: nil) {
                store.match(builds: status.builds, version: status.version.versionString, appID: app.id)
            }
            try? await Task.sleep(for: ChangeAppBuildMatch.interval)
        }
    }

    private struct WatchKey: Hashable {
        var appID: StoreApp.ID
        var waiting: [ChangeAppLink.ID]
    }
}

extension View {
    /// Change the App…'s sheet, toast and build watch for `app`.
    func changeAppPresenter(app: StoreApp, release: any ReleaseServices) -> some View {
        modifier(ChangeAppPresenter(app: app, release: release))
    }
}
