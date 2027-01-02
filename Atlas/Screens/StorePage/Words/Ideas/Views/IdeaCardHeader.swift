//
//  IdeaCardHeader.swift
//  Atlas
//

import SwiftUI

/// A card of ideas' title and what it holds, with Change Country… at its
/// side or below it when it doesn't fit.
struct IdeaCardHeader: View {
    let title: String
    let text: String
    /// Nil leaves the button out.
    var onChangeCountry: (() -> Void)?

    var body: some View {
        WrappingRow(spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Metrics.wordNoteSpacing) {
                Text(title)
                    .atlasTextStyle(.title3)
                    .foregroundStyle(Palette.label)
                    .accessibilityAddTraits(.isHeader)
                Text(text)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .growsInRow(minWidth: Metrics.versionBarTextMinWidth)
            if let onChangeCountry {
                Button(action: onChangeCountry) {
                    Text("Change Country…", comment: "kind:button · Check Words, the same words in another country")
                }
                .secondaryButton()
                .fixedSize()
                .accessibilityIdentifier("words.changeCountry")
            }
        }
    }
}
