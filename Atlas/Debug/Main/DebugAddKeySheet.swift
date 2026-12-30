//
//  DebugAddKeySheet.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Add a Key… for a scene with keys of its own: the main window's sheet
/// follows the app's session, not the scene's.
struct DebugAddKeySheet: ViewModifier {
    let session: AppSession?

    func body(content: Content) -> some View {
        content.sheet(isPresented: isPresented) {
            if let session {
                AddKeySheet(keyKind: session.addingKeyKind)
                    .environment(session)
            }
        }
    }

    private var isPresented: Binding<Bool> {
        Binding { session?.isAddingKey ?? false } set: { session?.isAddingKey = $0 }
    }
}
#endif
