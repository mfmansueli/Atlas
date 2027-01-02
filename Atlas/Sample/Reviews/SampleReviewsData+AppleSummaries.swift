//
//  SampleReviewsData+AppleSummaries.swift
//  Atlas
//

import Foundation

// What Apple's AI would say of Lumen's reviews, country by country: made
// up, about the same subjects as the reviews.
extension SampleReviewsData {
    static var appleSummaries: [AppleReviewSummary] {
        [
            summary(
                "US", "en-US", "en", day: 14,
                "Reviewers like the calm design, the evening prompts and that there are no ads. Since the last update some say iCloud no longer syncs "
                    + "between iPhone and iPad."
            ),
            summary(
                "DE", "de-DE", "de", day: 14,
                "Viele loben die ruhige Gestaltung und die täglichen Fragen. Mehrere berichten, dass der iCloud-Abgleich seit Version 1.3 nicht mehr "
                    + "funktioniert.",
                translation: "Many praise the calm design and the daily questions. Several report that iCloud sync has stopped working since version 1.3."
            ),
            summary(
                "JP", "ja", "ja", day: 13,
                "落ち着いたデザインと毎日の質問が好評です。一方で、料金が高いという声や、iCloudで同期されないという声があります。",
                translation: "The calm design and the daily questions are well liked. Some say the price is high, or that iCloud doesn’t sync."
            ),
            summary(
                "BR", "pt-BR", "pt", day: 12,
                "As pessoas gostam de escrever todas as noites e elogiam o visual. Algumas acham o preço alto e pedem um widget escuro.",
                translation: "People like writing every night and praise the look. Some find the price high and ask for a dark widget."
            ),
        ]
    }

    private static func summary(
        _ territory: String, _ locale: String, _ language: String, day: Int, _ text: String, translation: String? = nil
    ) -> AppleReviewSummary {
        AppleReviewSummary(
            id: "summary-\(territory.lowercased())", territory: territory, platform: "IOS", locale: locale, languageCode: language, text: text,
            date: date(month: 11, day: day), translation: translation
        )
    }

    /// `archive` with Apple's summaries in it, as the Sample App has it.
    static var archiveWithSummaries: ReviewsArchive {
        var archive = archive
        archive.appleSummaries = appleSummaries
        archive.appleSummariesReadAt = today
        return archive
    }
}
