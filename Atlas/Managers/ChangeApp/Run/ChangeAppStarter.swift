//
//  ChangeAppStarter.swift
//  Atlas
//

import Foundation

/// Starts Change the App…'s run (board 100): Start on a Branch makes the
/// change and its branch, Try Again goes on with the same branch and the
/// error. Claude Code works in the app's linked project folder with the
/// branch-scoped permissions (`ClaudeCodePermissions.changeApp`). When
/// Atlas can't start it, the prompt goes on the clipboard and the sheet
/// says so in amber.
@MainActor
enum ChangeAppStarter {
    /// Start on a Branch: `baseBranch` is the branch the project is on
    /// (`ChangeAppProject.currentBranch`), when Atlas could read it.
    @discardableResult
    static func start(
        _ request: ChangeAppRequest, folder: String, baseBranch: String?, store: ChangeAppStore, launcher: ClaudeCodeLauncher,
        copy: @escaping @MainActor (String) -> Void = AssistantAskStarter.copyToPasteboard
    ) -> ChangeAppLink {
        let link = store.begin(request, folder: folder, baseBranch: baseBranch)
        launch(link, prompt: ChangeAppAskPrompt.text(for: link), store: store, launcher: launcher, copy: copy)
        return link
    }

    /// Try Again: the same branch, told what failed.
    static func retry(
        _ link: ChangeAppLink, store: ChangeAppStore, launcher: ClaudeCodeLauncher,
        copy: @escaping @MainActor (String) -> Void = AssistantAskStarter.copyToPasteboard
    ) {
        let problem = link.report?.problem.map { [link.report?.problemPlace, $0.message].compactMap(\.self).joined(separator: ": ") }
            ?? link.runProblem
        launch(link, prompt: ChangeAppAskPrompt.text(for: link, retrying: problem), store: store, launcher: launcher, copy: copy)
    }

    private static func launch(
        _ link: ChangeAppLink, prompt: String, store: ChangeAppStore, launcher: ClaudeCodeLauncher, copy: @escaping @MainActor (String) -> Void
    ) {
        guard launcher.mayStart else {
            copy(prompt)
            store.couldNotStart(link.id, reason: copiedReason)
            return
        }
        store.attach(runID: UUID(), to: link.id)
        Task {
            let runID = await launcher.start(
                .changeApp(linkID: link.id), appID: link.appID, appName: link.request.appName, prompt: prompt, folder: link.projectFolder
            )
            if let runID {
                store.attach(runID: runID, to: link.id)
            } else {
                copy(prompt)
                store.couldNotStart(link.id, reason: copiedReason)
            }
        }
    }

    private static var copiedReason: String {
        String(
            localized: "Claude Code couldn’t start here. The request is copied: paste it into Claude Code in the project’s folder.",
            comment: "kind:error · Change the App… couldn't start Claude Code"
        )
    }
}
