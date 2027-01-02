//
//  ReviewTranslationLine.swift
//  Atlas
//

import SwiftUI

/// "Translated from German", with the button that shows the text as it was
/// written and back.
struct ReviewTranslationLine: View {
    let note: String
    /// "Show Original"; nil when there's nothing to switch to.
    let toggleTitle: String?
    let identifier: String
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: Spacing.xSmall) {
            Image(systemName: "globe")
                .font(.subheadline)
                .foregroundStyle(Palette.label3)
                .accessibilityHidden(true)
            Text(note)
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
            if let toggleTitle {
                Button(toggleTitle, action: onToggle)
                    .buttonStyle(.link)
                    .controlSize(.regular)
                    .accessibilityIdentifier(identifier)
            }
        }
    }
}
