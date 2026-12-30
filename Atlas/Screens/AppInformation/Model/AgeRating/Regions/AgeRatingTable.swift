//
//  AgeRatingTable.swift
//  Atlas
//

import Foundation

/// One of Apple's tables of age rating values, copied row by row from
/// "Age ratings values and definitions" in App Store Connect Help
/// (developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions,
/// read December 30, 2026): the lowest rating first, with what an app with
/// that rating may contain.
///
/// The tables themselves are in `AgeRatingTable+Apple.swift`; a test checks
/// each row.
struct AgeRatingTable: Hashable, Sendable {
    /// "Infrequent profanity and crude humor", "Loot boxes".
    struct Entry: Hashable, Sendable {
        let question: AgeRatingQuestion
        let answer: AgeRatingAnswer

        static func infrequent(_ question: AgeRatingQuestion) -> Entry { Entry(question: question, answer: .infrequent) }
        static func frequent(_ question: AgeRatingQuestion) -> Entry { Entry(question: question, answer: .frequent) }
        static func yes(_ question: AgeRatingQuestion) -> Entry { Entry(question: question, answer: .affirmative) }
    }

    struct Row: Hashable, Sendable {
        /// As Apple writes it there: "13+", "A12", "All".
        let title: String
        /// The `AppStoreAgeRating` value of the API.
        let apiValue: String
        /// The global rating this row stands for where Apple's table leaves
        /// something out: an override, which moves every region, or an answer
        /// the region's table doesn't list. Nil when a neighbor is closer.
        var standsFor: AgeRating?
        let entries: [Entry]
    }

    let rows: [Row]

    /// The highest row that lists one of the answers; nil when none does.
    func row(for answers: AgeRatingAnswers) -> Row? {
        rows.last { row in row.entries.contains { answers[$0.question] == $0.answer } }
    }

    /// Whether a row lists `answer` to `question`.
    func lists(_ question: AgeRatingQuestion, _ answer: AgeRatingAnswer) -> Bool {
        rows.contains { $0.entries.contains(Entry(question: question, answer: answer)) }
    }

    /// The row that stands for a global rating.
    func row(standingFor rating: AgeRating) -> Row? {
        rows.last { row in row.standsFor.map { $0 <= rating } ?? false }
    }

    /// Where a row is, lowest first.
    func rank(of row: Row) -> Int { rows.firstIndex(of: row) ?? 0 }
}
