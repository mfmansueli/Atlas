//
//  WordsTopLine.swift
//  Atlas
//

import SwiftUI

/// "‹ Store Page  Next Version · 1.4" over Check Words, in place of the
/// version tabs: the words are the next version's. ⌘[ goes back too.
struct WordsTopLine: View {
    let number: String?
    let onBack: () -> Void

    var body: some View {
        HStack(spacing: Spacing.medium) {
            Button(action: onBack) {
                HStack(spacing: Spacing.tiny) {
                    Image(systemName: "chevron.left")
                        .accessibilityHidden(true)
                    Text("Store Page", comment: "kind:button · Check Words, goes back")
                }
            }
            .plainButton()
            .keyboardShortcut("[", modifiers: .command)
            .help(String(localized: "Back to the Store Page  ⌘[", comment: "kind:tooltip"))
            .accessibilityLabel(Text("Back to the Store Page", comment: "kind:accessibility-label"))
            .accessibilityIdentifier("words.back")
            if let number {
                Text("Next Version · \(number)", comment: "kind:label · Check Words, the version the words are for")
                    .foregroundStyle(Palette.label2)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            Spacer(minLength: 0)
        }
        .atlasTextStyle(.callout)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("words.topLine")
    }
}

#Preview {
    WordsTopLine(number: "1.4") {}
        .padding()
        .frame(width: 600)
}
