//
//  WordChip.swift
//  Atlas
//

import SwiftUI

/// A keyword as a chip (README-DS §25): neutral, the chosen one (or one just
/// added from Apple's ideas) in the accent, one a suggestion brings in the AI tint, one it takes out struck
/// through.
struct WordChip: View {
    let word: String
    let state: WordChipState
    let action: () -> Void

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Button(action: action) {
            Text(word)
                .atlasTextStyle(.callout)
                .fontWeight(state.isChosen || state == .added ? .semibold : .regular)
                .strikethrough(state == .suggestedOut)
                .lineLimit(1)
                .foregroundStyle(foreground)
                .padding(.horizontal, Metrics.wordChipPadding)
                .frame(height: Metrics.wordChipHeight)
                .background(background, in: Capsule())
                .overlay {
                    if let edge { Capsule().strokeBorder(edge, lineWidth: 1) }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(word))
        .accessibilityValue(Text(state.accessibilityValue ?? ""))
        .accessibilityAddTraits(state.isChosen ? .isSelected : [])
        .accessibilityIdentifier("words.chip.\(word)")
    }

    private var foreground: Color {
        switch state {
        case .plain: Palette.label
        case .chosen, .added: Palette.accentText
        case .suggestedIn, .suggestedInShown: Palette.ai
        case .suggestedOut: Palette.label2
        }
    }

    private var background: Color {
        switch state {
        case .plain, .suggestedOut: Palette.fill2
        case .chosen, .added: Palette.accentTint
        case .suggestedIn, .suggestedInShown: Palette.aiSurface
        }
    }

    private var edge: Color? {
        switch state {
        case .chosen, .added: Palette.accent
        case .suggestedIn, .suggestedInShown: Palette.aiEdge
        case .plain, .suggestedOut: contrast == .increased ? Palette.separator2 : nil
        }
    }
}

#Preview {
    HStack {
        WordChip(word: "journal", state: .plain) {}
        WordChip(word: "mood", state: .chosen) {}
        WordChip(word: "memories", state: .suggestedOut) {}
        WordChip(word: "prompts", state: .suggestedIn) {}
        WordAddChip {}
    }
    .padding()
}
