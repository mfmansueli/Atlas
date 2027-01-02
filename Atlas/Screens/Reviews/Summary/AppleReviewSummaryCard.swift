//
//  AppleReviewSummaryCard.swift
//  Atlas
//

import SwiftUI

/// Apple's own summary of a country's reviews: whose words they are, where
/// and when. Nothing Atlas or an assistant brought, so it has no purple.
struct AppleReviewSummaryCard: View {
    let summary: AppleReviewSummary
    let text: ReviewDisplayText
    let namesPlatform: Bool
    /// "4 more countries have one…", under the last card.
    let othersText: String?
    let onToggleTranslation: () -> Void

    var body: some View {
        Card(padding: Spacing.medium) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: Spacing.small) {
                FlagTile(regionCode: summary.territory)
                Text(placeText)
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("reviews.appleSummary.place")
            }
            Text(text.body)
                .font(.callout)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, text.isRightToLeft ? .rightToLeft : .leftToRight)
                .accessibilityIdentifier("reviews.appleSummary.text")
            if let note = text.note {
                ReviewTranslationLine(
                    note: note, toggleTitle: text.toggleTitle, identifier: "reviews.appleSummary.translation", onToggle: onToggleTranslation
                )
            }
            Text(String(
                localized: "Apple’s AI wrote it from the reviews there.",
                comment: "kind:footnote · Reviews, under Apple’s own summary of a country’s reviews"
            ))
            .font(.footnote)
            .foregroundStyle(Palette.label2)
            .frame(maxWidth: .infinity, alignment: .leading)
            if let othersText {
                Text(othersText)
                    .font(.footnote)
                    .foregroundStyle(Palette.label2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("reviews.appleSummary.others")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text([title, placeText].joined(separator: ", ")))
        .accessibilityIdentifier("reviews.appleSummary")
    }

    private var title: String {
        String(localized: "Apple’s summary", comment: "kind:card-title · Reviews, Apple’s own summary of a country’s reviews")
    }

    /// "Germany · Nov 14", with the platform when Apple has one for several.
    private var placeText: String {
        let platform = namesPlatform ? StorePageVersion.title(ofPlatform: summary.platform) : nil
        return [summary.territoryName, platform, ReviewText.day(summary.date)].compactMap(\.self).joined(separator: " · ")
    }
}
