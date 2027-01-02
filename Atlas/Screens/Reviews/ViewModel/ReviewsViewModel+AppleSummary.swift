//
//  ReviewsViewModel+AppleSummary.swift
//  Atlas
//

import Foundation

// Apple's own summary of the reviews, beside the list: the chosen
// country's, in the app's language once it's translated on this Mac.
extension ReviewsViewModel {
    var appleSummary: AppleReviewSummaryChoice {
        AppleReviewSummaryChoice(archive.appleSummaries ?? [], country: territoryFilter, territories: territories.map(\.code))
    }

    /// The text with the line that says what was done with it, as a
    /// review's card has.
    func displayText(for summary: AppleReviewSummary) -> ReviewDisplayText {
        ReviewDisplayText(
            title: "", body: summary.text, language: summary.languageCode, translation: summary.translation.map { ReviewTranslation(title: "", body: $0) },
            showsTranslation: showsTranslation(summary)
        )
    }

    func toggleTranslation(_ summary: AppleReviewSummary) {
        translationOverrides[summary.id] = !showsTranslation(summary)
    }

    private func showsTranslation(_ summary: AppleReviewSummary) -> Bool {
        translationOverrides[summary.id] ?? translates
    }
}
