//
//  AssistantConnection+Action.swift
//  Atlas
//

import Foundation

@MainActor
extension AssistantConnection.Action {
    var title: String {
        switch self {
        case .reconnect: String(localized: "Reconnect…", comment: "kind:button · the assistant’s popover, after a refused token")
        case .chooseFolder: String(localized: "Choose Folder…", comment: "kind:button · the assistant’s popover, the app’s project folder")
        }
    }

    /// Reconnect… opens setup at the assistant, for a new command; Choose
    /// Folder… asks for the app's project folder.
    func perform(appID: StoreApp.ID, appName: String, navigator: WorkspaceNavigator, launcher: ClaudeCodeLauncher) {
        switch self {
        case .reconnect:
            navigator.assistantSetupMethod = .assistant
            navigator.isAssistantSetupPresented = true
        case .chooseFolder:
            launcher.chooseProjectFolder(for: appID, appName: appName)
        }
    }
}
