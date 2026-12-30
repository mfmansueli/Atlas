//
//  LanguageBarAcceptsRightAwayLine.swift
//  Atlas
//

import SwiftUI

/// Under the bar while Accept All Languages doesn't show the suggestions
/// first: it says so, with Ask First to change it back.
struct LanguageBarAcceptsRightAwayLine: View {
    let onAskFirst: () -> Void

    var body: some View {
        HStack(spacing: Spacing.small) {
            Pill(text: String(localized: "Accepts right away"), style: .accent)
                .fixedSize()
            Text("Accept All Languages doesn’t show the suggestions first. You can undo each time.")
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
                .lineLimit(2)
            Button("Ask First", action: onAskFirst)
                .buttonStyle(.link)
                .font(.subheadline)
                .accessibilityIdentifier("languageBar.askFirst")
        }
        .padding(.leading, Spacing.xxSmall)
    }
}
