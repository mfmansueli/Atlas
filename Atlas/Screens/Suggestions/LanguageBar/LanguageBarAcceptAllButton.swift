//
//  LanguageBarAcceptAllButton.swift
//  Atlas
//

import SwiftUI

/// Accept All Languages with how many wait in every language, in the
/// language bar and the Store Page's version bar. Once every language is
/// reviewed it's a plain ✓ that says so, not a blue button that does
/// nothing. The bar around it picks the button's style.
struct LanguageBarAcceptAllButton: View {
    let model: LanguageBarModel
    /// Accept All Languages is part of Pro and the person is on Free.
    var showsProChip = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xSmall) {
                Image(systemName: model.totalCount > 0 ? "sparkles" : "checkmark")
                    .imageScale(.small)
                Text(model.acceptAllTitle)
                SuggestionBadge(count: model.totalCount)
                if showsProChip { ProChip(isOnAccent: model.totalCount > 0) }
            }
        }
        .disabled(model.totalCount == 0)
        .accessibilityLabel(Text(model.acceptAllAccessibilityText))
        .accessibilityIdentifier("languageBar.acceptAll")
    }
}
