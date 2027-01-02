//
//  ExtrasReviewSection+Artwork.swift
//  Atlas
//

import SwiftUI

/// The header and search results card (board 94): its checkbox for every
/// language, Test with Product Page Optimization…, then one row per
/// language, "Screenshots · German · Header and search: Header added,
/// Search results artwork replaced", with that language's files and what
/// their checks found.
extension ExtrasReviewSection {
    var artworkCard: some View {
        let title = String(localized: "Header and search", comment: "kind:section-title · Review & Push")
        let languages = plan.artworkLanguages
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Spacing.small) {
                wholeCardCheck(plan.artworkItems, title: title, identifier: "storeArtwork")
                Text(title)
                    .atlasTextStyle(.callout)
                    .fontWeight(.semibold)
                Spacer(minLength: Spacing.small)
                pageTestButton
                testButton(plan.testPlacements)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            .background(Palette.fill1)
            if languages.isEmpty {
                Text(plan.discardedCount > 0
                    ? String(localized: "Nothing waiting: discarded or already on App Store Connect.")
                    : String(localized: "On App Store Connect in every language."))
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .padding(.horizontal, Spacing.medium)
                    .padding(.vertical, Spacing.small)
            } else {
                ForEach(Array(languages.enumerated()), id: \.element.id) { index, language in
                    if index > 0 { Divider() }
                    artworkRow(language)
                }
            }
        }
        .background(Palette.raised)
        .clipShape(RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
                .strokeBorder(Palette.separator)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.extras.card.storeArtwork")
    }

    /// One language: what changes on its page, its files, their findings.
    private func artworkRow(_ language: ExtrasArtworkLanguage) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(language.title)
                .atlasTextStyle(.callout)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Spacing.medium)
                .padding(.top, Spacing.small)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("review.extras.language.\(language.id).title")
            FlowLayout(alignment: .top, spacing: Spacing.small, lineSpacing: Spacing.small) {
                ForEach(language.items) { item in
                    ExtrasReviewTile(item: item, extras: extras, caption: item.kindTitle) { viewModel.openExtra(item, in: plan) }
                }
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            .frame(maxWidth: .infinity, alignment: .leading)
            findings(language.items, identifier: language.id)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.extras.language.\(language.id)")
    }
}
