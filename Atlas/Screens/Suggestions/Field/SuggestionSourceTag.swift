//
//  SuggestionSourceTag.swift
//  Atlas
//

import SwiftUI

/// Who suggested a value, outlined and neutral: "AL Built-in", "CC Claude
/// Code", "AP AI provider", "AI Apple, on this Mac". Purple is for the "Suggested" pill, not this.
struct SuggestionSourceTag: View {
    let source: SuggestionSource
    /// "Apple" beside a heading, where the whole name doesn't fit.
    var isShort = false

    var body: some View {
        HStack(spacing: Spacing.xxSmall) {
            AssistantMonogram(letters: source.monogram)
            Text(title)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
        }
        .padding(.leading, 2)
        .padding(.trailing, Spacing.xSmall)
        .frame(height: 18)
        .overlay(Capsule().strokeBorder(Palette.separator2, lineWidth: 1))
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(source.title))
    }

    private var title: String {
        if isShort, let name = source.assistantName, AppleModelSource.isSource(name) { return AppleModelSource.shortTitle }
        return source.title
    }
}

#Preview {
    HStack {
        SuggestionSourceTag(source: .builtIn)
        SuggestionSourceTag(source: .assistant(client: "Claude Code"))
        SuggestionSourceTag(source: .aiProvider)
    }
    .padding()
}
