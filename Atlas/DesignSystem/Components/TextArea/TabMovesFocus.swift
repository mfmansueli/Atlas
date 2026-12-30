//
//  TabMovesFocus.swift
//  Atlas
//

import SwiftUI

/// Tab in a text area goes to the next field and ⇧Tab to the one before,
/// as in every other field. An App Store text has no use for a tab
/// character, and without this the keyboard can't leave the area.
struct TabMovesFocus: ViewModifier {
    /// What ⇧Tab types.
    private static let backTab = KeyEquivalent("\u{19}")

    func body(content: Content) -> some View {
        content.onKeyPress(keys: [.tab, Self.backTab]) { press in
            guard let window = NSApplication.shared.keyWindow else { return .ignored }
            if press.key == Self.backTab || press.modifiers.contains(.shift) {
                window.selectPreviousKeyView(nil)
            } else {
                window.selectNextKeyView(nil)
            }
            return .handled
        }
    }
}

extension View {
    /// Tab moves on from this text area instead of typing a tab.
    func tabMovesFocus() -> some View {
        modifier(TabMovesFocus())
    }
}
