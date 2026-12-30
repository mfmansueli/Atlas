//
//  WordsNote.swift
//  Atlas
//

import SwiftUI

/// A quiet note in Check Words: why some words wait, what Apple Ads would
/// add, what "No score" means. Neutral, or amber when something needs the
/// person; at most one button, never a filled one.
struct WordsNote<Actions: View>: View {
    let title: String
    let text: String
    var needsPerson = false
    @ViewBuilder var actions: () -> Actions

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            VStack(alignment: .leading, spacing: Metrics.wordNoteSpacing) {
                Text(title)
                    .atlasTextStyle(.headline)
                    .foregroundStyle(Palette.label)
                    .accessibilityAddTraits(.isHeader)
                Text(text)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            actions()
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(needsPerson ? Palette.warnTint : Palette.fill1, in: shape)
        .overlay {
            if contrast == .increased { shape.strokeBorder(Palette.separator2, lineWidth: 1) }
        }
        .accessibilityElement(children: .contain)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }
}

extension WordsNote where Actions == EmptyView {
    init(title: String, text: String, needsPerson: Bool = false) {
        self.init(title: title, text: text, needsPerson: needsPerson) { EmptyView() }
    }
}

#Preview {
    VStack {
        WordsNote(title: "Apple’s search asked for a pause", text: "8 of 11 words are done. The other 3 come in about a minute, on their own.")
        WordsNote(title: "Add Apple’s popularity score", text: "From Apple Ads, with its own account and key.") {
            Button {} label: { Text(verbatim: "Connect Apple Ads…") }.secondaryButton()
        }
    }
    .padding()
    .frame(width: 320)
}
