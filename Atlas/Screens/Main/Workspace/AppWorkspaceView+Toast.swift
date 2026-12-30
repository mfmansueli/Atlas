//
//  AppWorkspaceView+Toast.swift
//  Atlas
//

import SwiftUI

/// What the Undo and the other button of a toast do.
extension AppWorkspaceView {
    func undo(_ toast: WorkspaceToast) {
        if toast.undoesStartOver { sample?.undoStartOver() }
        guard toast.undo != nil || toast.putOff != nil else { return }
        if let undo = toast.undo { SuggestionRunAcceptance.undo(undo, queue: changes, store: suggestions) }
        if let row = toast.unfixes { OverviewFixedStore.shared.remove(row, for: app.id) }
        switch toast.putOff {
        case let .row(id, appID): OverviewPutOffStore.shared.bringBack(id, appID: appID)
        case let .planStep(id, appID): GrowPlanStore.shared.undo(id, appID: appID)
        case nil: break
        }
        navigator.toast = nil
    }

    func act(on toast: WorkspaceToast) {
        navigator.toast = nil
        switch toast.action {
        case let .openAnalytics(appID): navigator.open(.analytics, appID: appID)
        case let .openOverview(appID): navigator.open(.overview, appID: appID)
        case .suggestEverything: navigator.suggestEverything()
        case let .showAppChange(linkID): ChangeAppStore.shared.present(linkID: linkID)
        case let .showInActivity(pushID): navigator.openActivity(highlighting: pushID)
        case .openAssistantSettings:
            SettingsNavigation.shared.pane = .assistants
            openSettings()
        case nil: break
        }
    }
}
