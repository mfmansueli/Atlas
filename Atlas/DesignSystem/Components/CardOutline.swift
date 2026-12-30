//
//  CardOutline.swift
//  Atlas
//

import SwiftUI

/// The hairline round a raised box (README — Design system §6): stronger
/// and 1 pt wide with Increase Contrast, where a card on the page's
/// background would hardly show. Purple round a suggestion's field.
struct CardOutline: ViewModifier {
    var cornerRadius: CGFloat = Radius.card
    var hasSuggestion = false

    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        content.overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(color, lineWidth: isIncreased || hasSuggestion ? 1 : 0.5)
        }
    }

    private var isIncreased: Bool { contrast == .increased }

    private var color: Color {
        if hasSuggestion { return isIncreased ? Palette.aiMark : Palette.aiMark.opacity(0.55) }
        return isIncreased ? Palette.separator2 : Palette.separator
    }
}

extension View {
    func cardOutline(cornerRadius: CGFloat = Radius.card, hasSuggestion: Bool = false) -> some View {
        modifier(CardOutline(cornerRadius: cornerRadius, hasSuggestion: hasSuggestion))
    }
}
