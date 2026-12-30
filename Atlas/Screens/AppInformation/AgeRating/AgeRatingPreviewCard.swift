//
//  AgeRatingPreviewCard.swift
//  Atlas
//

import SwiftUI

/// The rating preview: the rating the App Store shows (or would, with what
/// waits in Review & Push), what the answers calculate, what App Store
/// Connect has now, and the regional ratings: what the answers add up to
/// beside Apple's own value in each country.
struct AgeRatingPreviewCard: View {
    let preview: AgeRatingPreview
    let currentRating: String?
    /// Apple's rating in each country, for the answers it has; nil when it
    /// couldn't be read.
    var apple: AgeRatingTerritoryValues?
    /// Nothing waits in Review & Push: Apple's values are the ones that
    /// count.
    var isSaved = false
    let changesWithPush: Bool

    /// Apple's rating when it's the one that counts, else the answers'.
    private var shownRating: String {
        guard isSaved, let everywhere = apple?.everywhereElse else { return preview.effective.title }
        return AgeRatingTerritoryValues.title(everywhere)
    }

    var body: some View {
        Card {
            Text("Rating preview")
                .atlasTextStyle(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Palette.label2)
            HStack(alignment: .top, spacing: Spacing.medium) {
                Text(shownRating)
                    .font(.largeTitle.weight(.semibold))
                    .monospacedDigit()
                    .frame(width: 64, height: 64)
                    .overlay(RoundedRectangle(cornerRadius: Radius.field, style: .continuous).strokeBorder(Palette.label, lineWidth: 2))
                    .accessibilityLabel(Text("Rating \(shownRating)"))
                    .accessibilityIdentifier("appInformation.age.rating")
                VStack(alignment: .leading, spacing: 2) {
                    Text("Calculated: **\(preview.calculated.title)**")
                    Text("In App Store Connect now: \(currentRating ?? String(localized: "not rated"))")
                        .foregroundStyle(Palette.label2)
                }
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            }
            if changesWithPush {
                Pill(text: String(localized: "Changes on push"), systemImage: "circle.fill", style: .accent)
            }
            AgeRatingRegionList(preview: preview, apple: apple, isSaved: isSaved)
        }
        .accessibilityIdentifier("appInformation.age.preview")
    }
}

#Preview {
    AgeRatingPreviewCard(
        preview: AgeRatingCalculator.preview(for: AgeRatingAnswers([.wellness: .affirmative])),
        currentRating: "4+",
        apple: AgeRatingTerritoryValues(values: ["USA": "FOUR_PLUS", "BRA": "L", "KOR": "ALL", "VNM": "ZERO_ZERO", "AUS": "FOUR_PLUS"]),
        changesWithPush: true
    )
    .frame(width: 250)
    .padding()
}
