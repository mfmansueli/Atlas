//
//  WordTableHeader.swift
//  Atlas
//

import SwiftUI

/// The columns' names over the words' table.
struct WordTableHeader: View {
    var showsWord = true
    let hasPopularity: Bool

    var body: some View {
        WordColumnsLayout(hasPopularity: hasPopularity, isEven: !showsWord) {
            if showsWord {
                Text("Word", comment: "kind:column · Check Words")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if hasPopularity {
                name(Text("Popularity", comment: "kind:column · Check Words, Apple's popularity score"), isFirst: !showsWord)
            }
            name(
                Text("With \(AnalyticsText.thousand)+ ratings", comment: "kind:column · Check Words, how many apps have a thousand ratings or more"),
                isFirst: !showsWord && !hasPopularity
            )
            name(Text("Word in the name", comment: "kind:column · Check Words, how many apps have the word in their name"), isFirst: false)
        }
        .atlasTextStyle(.subheadline)
        .fontWeight(.semibold)
        .foregroundStyle(Palette.label2)
        .padding(.vertical, Metrics.wordHeaderPadding)
        .accessibilityHidden(true)
    }

    private func name(_ text: Text, isFirst: Bool) -> some View {
        text
            .multilineTextAlignment(isFirst ? .leading : .trailing)
            .padding(.leading, isFirst ? 0 : Spacing.small)
            .frame(maxWidth: .infinity, alignment: isFirst ? .leading : .trailing)
    }
}
