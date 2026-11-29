//
//  ChangeAppSheet.swift
//  Atlas
//

import AppKit
import SwiftUI

/// Change the App… (README-DS §18.6, board 100): asks Claude Code to make a
/// change in the app's code, on a new branch of its linked project, and
/// follows it to the diff. Link the project first when the app has none;
/// then Start on a Branch, the run's four steps, the diff with what's
/// next (upload a build in Xcode) or the failure in amber with Try Again.
/// Closing the diff hands the change to Atlas's build watch.
struct ChangeAppSheet: View {
    let presentation: ChangeAppPresentation
    var store: ChangeAppStore = .shared

    @Environment(ClaudeCodeLauncher.self) private var launcher
    @Environment(\.dismiss) private var dismiss
    /// The linked folder (or the one found) as read: its project and
    /// whether it builds the app.
    @State private var project: ChangeAppProject?
    @State private var baseBranch: String?

    private var request: ChangeAppRequest { presentation.request }
    private var link: ChangeAppLink? { store.link(presentation.linkID) }
    private var folder: String? { launcher.projectFolder(for: request.appID) }

    var body: some View {
        let run = launcher.run(link?.runID)
        Group {
            switch ChangeAppSheetState.make(folder: folder, link: link, run: run) {
            case .unlinked:
                ChangeAppUnlinkedView(request: request, found: project, actions: actions)
            case .start:
                ChangeAppStartView(
                    request: request, project: project, folder: folder ?? "", branch: newBranch, baseBranch: baseBranch, actions: actions
                )
            case let .running(progress):
                if let link { ChangeAppRunningView(link: link, progress: progress, actions: actions) }
            case .changed:
                if let link { ChangeAppDiffView(link: link, actions: actions) }
            case .failed:
                if let link {
                    ChangeAppFailedView(link: link, reached: ChangeAppProgress.make(activity: run?.activity ?? []).current, actions: actions)
                }
            }
        }
        .task(id: folder ?? launcher.keptSuggestion(for: request.appID)) { await readProject() }
    }

    #if DEBUG
    /// `change-app-unlinked`: the project Atlas found, without reading a
    /// folder.
    static var debugFoundProject: ChangeAppProject?
    #endif

    private var newBranch: String {
        ChangeAppTitle.branch(for: request.title, taken: Set(store.links(appID: request.appID).map(\.branch)))
    }

    /// The linked folder, or the one setup would keep, read off the main
    /// actor: its project, bundle IDs and branch.
    private func readProject() async {
        #if DEBUG
        if let found = Self.debugFoundProject {
            project = found
            return
        }
        #endif
        let bundleID = request.bundleID
        if folder != nil {
            let read = await launcher.readProjectFolder(for: request.appID) { url in
                (ChangeAppProject.read(folder: url.path(percentEncoded: false), bundleID: bundleID), ChangeAppProject.currentBranch(in: url))
            }
            project = read?.0
            baseBranch = read?.1
        } else if let suggestion = launcher.keptSuggestion(for: request.appID) {
            project = await Task.detached { ChangeAppProject.read(folder: suggestion, bundleID: bundleID) }.value
        } else {
            project = nil
        }
    }

    private var actions: ChangeAppSheetActions {
        ChangeAppSheetActions(
            start: start,
            useProject: { if let found = project?.folder { launcher.setProjectFolder(found, for: request.appID) } },
            chooseFolder: { launcher.chooseProjectFolder(for: request.appID, appName: request.appName) },
            stop: { if let runID = link?.runID { launcher.stop(runID) } },
            showOutput: { launcher.shownRunID = link?.runID },
            openInXcode: openInXcode,
            retry: { if let link { ChangeAppStarter.retry(link, store: store, launcher: launcher) } },
            close: close
        )
    }

    private func start() {
        guard let folder else { return }
        ChangeAppStarter.start(request, folder: folder, baseBranch: baseBranch, store: store, launcher: launcher)
    }

    /// Opens the project in Xcode; Atlas then waits for its build.
    private func openInXcode() {
        if let link {
            let path = project?.projectPath ?? link.projectFolder
            NSWorkspace.shared.open(URL(filePath: path))
        }
        close()
    }

    /// The diff closed: the change waits for a build with it.
    private func close() {
        if let link, link.phase == .changed { store.followBuild(link.id) }
        store.presented = nil
        dismiss()
    }
}
