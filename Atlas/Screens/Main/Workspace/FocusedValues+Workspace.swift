//
//  FocusedValues+Workspace.swift
//  Atlas
//

import SwiftUI

extension FocusedValues {
    /// The main window's navigator, for menu commands (⌘1–⌘9, ⌘R, ⇧⌘P).
    @Entry var workspaceNavigator: WorkspaceNavigator?
    /// Why the selected app's next version can't change now, for the menu
    /// commands that write into it; nil when it can.
    @Entry var versionLockReason: String?
}
