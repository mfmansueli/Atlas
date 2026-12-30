//
//  LanguageBarArrows.swift
//  Atlas
//

import SwiftUI

/// ‹ › to the previous or next language with suggestions (⌘[ and ⌘]).
struct LanguageBarArrows: View {
    let model: LanguageBarModel
    let onSelect: (StoreLocale) -> Void

    var body: some View {
        ControlGroup {
            Button {
                if let previous = model.previous { onSelect(previous) }
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(model.previous == nil || model.previous == model.current)
            .keyboardShortcut("[", modifiers: .command)
            .help(help(model.previous, String(localized: "Previous language with suggestions"), shortcut: "⌘["))
            .accessibilityLabel(Text(help(model.previous, String(localized: "Previous language with suggestions"))))
            .accessibilityIdentifier("languageBar.previous")
            Button {
                if let next = model.next { onSelect(next) }
            } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(model.next == nil || model.next == model.current)
            .keyboardShortcut("]", modifiers: .command)
            .help(help(model.next, String(localized: "Next language with suggestions"), shortcut: "⌘]"))
            .accessibilityLabel(Text(help(model.next, String(localized: "Next language with suggestions"))))
            .accessibilityIdentifier("languageBar.next")
        }
        .fixedSize()
    }

    /// "Next language with suggestions: German  ⌘]"; VoiceOver reads it
    /// without the shortcut.
    private func help(_ locale: StoreLocale?, _ title: String, shortcut: String? = nil) -> String {
        let help = locale.map { "\(title): \($0.name)" } ?? title
        return shortcut.map { "\(help)  \($0)" } ?? help
    }
}
