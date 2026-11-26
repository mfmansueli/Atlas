//
//  ScreenshotsLanguageShortcuts.swift
//  Atlas
//

import SwiftUI

/// ⌘[ and ⌘] on Screenshots: the previous or next language with captions
/// suggested, wrapping around (the language bar's arrows before board 93A).
/// Unseen; the strip is what shows the languages.
struct ScreenshotsLanguageShortcuts: View {
    let model: LanguageBarModel
    let onSelect: (StoreLocale) -> Void

    var body: some View {
        ZStack {
            Button(String(localized: "Previous Language with Suggestions", comment: "kind:menu · ⌘[ on Screenshots")) {
                if let previous = model.previous, previous != model.current { onSelect(previous) }
            }
            .keyboardShortcut("[", modifiers: .command)
            Button(String(localized: "Next Language with Suggestions", comment: "kind:menu · ⌘] on Screenshots")) {
                if let next = model.next, next != model.current { onSelect(next) }
            }
            .keyboardShortcut("]", modifiers: .command)
        }
        .buttonStyle(.plain)
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
