//
//  MainWindowContent.swift
//  Atlas
//

import SwiftUI

/// What fills the main window: the Sample App while it's open, the app
/// library of the key in use, or Welcome and Connect until there is one.
struct MainWindowContent: View {
    @Environment(AppSession.self) private var session
    @Environment(\.keyChecker) private var keyChecker
    /// The Sample App (README-DS §29).
    @Environment(SampleSession.self) private var sample
    /// Free's one account; nil in previews.
    @Environment(ProGate.self) private var pro: ProGate?

    var body: some View {
        if let workspace = sample.workspace, sample.isShown {
            SampleWorkspaceView(workspace: workspace)
            // The first run's steps go on after its key is saved.
        } else if let credentials = session.credentials, !session.isSettingUp {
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
                onCancelFirstSync: {
                    try? session.cancelFirstSync()
                    // The key is gone: the next one starts from its own apps.
                    sample.forgetWindow(for: credentials.keyID)
                },
                onTeamNameFound: { session.recordTeamName($0, for: credentials.keyID) },
                kept: sample.window(for: credentials.keyID)
            )
            // A different key is a different account: start over.
            .id(credentials)
        } else {
            WelcomeFlowView(
                checker: keyChecker, notice: session.loadErrorMessage, keyFinder: .forThisLaunch, defaults: Self.defaults,
                onConnect: { try session.connect($0, check: $1, continuesSetup: true) },
                onUndoConnect: { try? session.cancelFirstSync() },
                onFinish: {
                    session.finishSetup()
                    sample.close()
                },
                onTrySample: { sample.open() },
                onBackToSample: sample.isConnecting ? { sample.backToSample() } : nil
            )
        }
    }

    private static var defaults: UserDefaults? {
        #if DEBUG
        if DebugScene.requestedID != nil { return nil }
        #endif
        return .standard
    }
}
