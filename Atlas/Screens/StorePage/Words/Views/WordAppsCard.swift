//
//  WordAppsCard.swift
//  Atlas
//

import SwiftUI

/// The apps Apple's public search shows for the chosen word: names and
/// ratings only, most ratings first, never in Apple's order.
struct WordAppsCard: View {
    let word: String
    let reading: WordReading
    let onTryAgain: () -> Void

    /// "Some apps": the ones with the most ratings.
    static let shownApps = 4

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Metrics.wordNoteSpacing) {
                Text("“\(word)”", comment: "kind:title · Check Words, the chosen word")
                    .atlasTextStyle(.title3)
                    .foregroundStyle(Palette.label)
                    .accessibilityAddTraits(.isHeader)
                Text("Some apps Apple shows for it, by number of ratings.", comment: "kind:description · Check Words, over a word's apps")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            content
        }
        .accessibilityIdentifier("words.apps")
    }

    @ViewBuilder
    private var content: some View {
        switch reading {
        case .reading:
            VStack(alignment: .leading, spacing: Spacing.medium) {
                ForEach(0..<Self.shownApps, id: \.self) { index in
                    VStack(alignment: .leading, spacing: Spacing.xSmall) {
                        SkeletonLine(fraction: index.isMultiple(of: 2) ? 0.6 : 0.45)
                        SkeletonLine(fraction: 0.35, height: Metrics.skeletonCaptionLine)
                    }
                }
            }
            .padding(.vertical, Spacing.xSmall)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Reading Apple’s search.", comment: "kind:accessibility-label · Check Words, a row"))
        case .waiting:
            quiet(String(localized: "Its turn comes in about a minute, on its own.", comment: "kind:status · Check Words, the chosen word waits"))
        case .failed:
            VStack(alignment: .leading, spacing: Spacing.small) {
                quiet(String(localized: "Apple’s search didn’t answer.", comment: "kind:error · Check Words, the chosen word's apps"))
                Button("Try Again", action: onTryAgain)
                    .secondaryButton()
                    .accessibilityIdentifier("words.apps.tryAgain")
            }
        case let .read(facts):
            if facts.apps.isEmpty {
                quiet(String(localized: "It shows no apps for this word.", comment: "kind:empty-state · Check Words, Apple shows no app for the word"))
            } else {
                rows(facts)
            }
            Text(WordsViewModel.sourceText(facts.date))
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .accessibilityIdentifier("words.apps.source")
        }
    }

    private func rows(_ facts: WordFacts) -> some View {
        VStack(spacing: 0) {
            ForEach(facts.apps.prefix(Self.shownApps)) { app in
                if app.id != facts.apps.first?.id { Divider() }
                WordAppRow(app: app, hasWordInName: facts.hasWordInName(app))
            }
        }
    }

    private func quiet(_ text: String) -> some View {
        Text(text)
            .atlasTextStyle(.callout)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
    }
}
