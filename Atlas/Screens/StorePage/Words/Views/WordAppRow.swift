//
//  WordAppRow.swift
//  Atlas
//

import SwiftUI

/// An app Apple shows for the word: its name, whether the word is in it,
/// and its ratings in that country. No icon: it's another developer's app.
struct WordAppRow: View {
    let app: StoreSearchApp
    let hasWordInName: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.wordNoteSpacing) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                Text(app.name)
                    .atlasTextStyle(.headline)
                    .foregroundStyle(Palette.label)
                    .lineLimit(2)
                if hasWordInName {
                    Pill(text: Self.inTheName)
                        .fixedSize()
                }
            }
            Text(Self.ratings(app.ratingCount))
                .atlasTextStyle(.callout)
                .monospacedDigit()
                .foregroundStyle(Palette.label2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Metrics.wordRowPadding)
        .accessibilityElement(children: .combine)
    }

    static var inTheName: String {
        String(localized: "In the name", comment: "kind:badge · Check Words, the word is in the app's name")
    }

    static func ratings(_ count: Int) -> String {
        switch count {
        case 0: String(localized: "No ratings yet", comment: "kind:label · Check Words, an app's ratings")
        case 1: String(localized: "1 rating", comment: "kind:label · Check Words, an app's ratings")
        default: String(localized: "\(count.formatted()) ratings", comment: "kind:label · Check Words, an app's ratings")
        }
    }
}
