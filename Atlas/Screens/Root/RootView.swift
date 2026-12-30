//
//  RootView.swift
//  Atlas
//

import SwiftUI

/// The main window's content: Welcome and Connect until an API key is
/// saved, the app library of the key in use after, and the "Add Another
/// Key…" sheet. A DEBUG launch with `-AtlasDebugScene <id>` shows a canned
/// scene instead (`DebugScene`).
struct RootView: View {
    @Environment(AppSession.self) private var session
    @Environment(\.keyChecker) private var keyChecker
    /// Nil in previews.
    @Environment(BackgroundWork.self) private var background: BackgroundWork?
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow
    /// Free's one account; nil in previews.
    @Environment(ProGate.self) private var pro: ProGate?

    var body: some View {
        @Bindable var session = session
        Group {
            #if DEBUG
            if let id = DebugScene.requestedID {
                DebugSceneView(id: id).modifier(DebugSceneSettings())
            } else {
                content
            }
            #else
            content
            #endif
        }
        .sheet(isPresented: $session.isAddingKey, onDismiss: { session.addingKeyKind = nil }, content: {
            AddKeySheet(keyKind: session.addingKeyKind)
        })
        // The menu bar's Open Atlas and Settings…, and the close button
        // that hides this window instead of closing it.
        .background(MainWindowAccessor { AtlasLifecycle.shared.windows.attach($0) })
        .task {
            AtlasLifecycle.shared.openSettings = { openSettings() }
            AtlasLifecycle.shared.openMainWindow = { openWindow(id: "main") }
        }
        .onChange(of: session.credentials == nil) { _, isSignedOut in
            if isSignedOut { background?.detach() }
        }
    }

    @ViewBuilder
    private var content: some View {
        // The first run's steps go on after its key is saved.
        if let credentials = session.credentials, !session.isSettingUp {
            MainView(
                credentials: credentials,
                accounts: session.accounts,
                isFirstSync: session.firstSyncKeyID == credentials.keyID,
                onSelectAccount: { session.select(keyID: $0.keyID) },
                // In Free a second key opens the paywall first.
                onAddKey: {
                    session.addingKeyKind = nil
                    pro.requireNewAccount(accountCount: session.keys.count) { session.isAddingKey = true }
                },
                onFirstSyncFinished: session.finishFirstSync,
                onCancelFirstSync: { try? session.cancelFirstSync() },
                onTeamNameFound: { session.recordTeamName($0, for: credentials.keyID) }
            )
            // A different key is a different account: start over.
            .id(credentials)
        } else {
            WelcomeFlowView(
                checker: keyChecker, notice: session.loadErrorMessage, keyFinder: .forThisLaunch, defaults: .standard,
                onConnect: { try session.connect($0, check: $1, continuesSetup: true) },
                onUndoConnect: { try? session.cancelFirstSync() },
                onFinish: session.finishSetup
            )
        }
    }
}
