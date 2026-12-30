//
//  RootView.swift
//  Atlas
//

import SwiftUI

/// The main window: `MainWindowContent` and the "Add Another Key…" sheet. A
/// DEBUG launch with `-AtlasDebugScene <id>` shows a canned scene instead
/// (`DebugScene`).
struct RootView: View {
    @Environment(AppSession.self) private var session
    /// Nil in previews.
    @Environment(BackgroundWork.self) private var background: BackgroundWork?
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        @Bindable var session = session
        Group {
            #if DEBUG
            if let id = DebugScene.requestedID {
                DebugSceneView(id: id).modifier(DebugSceneSettings())
            } else {
                MainWindowContent()
            }
            #else
            MainWindowContent()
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
}
