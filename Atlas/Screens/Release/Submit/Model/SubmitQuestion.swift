//
//  SubmitQuestion.swift
//  Atlas
//

import Foundation

/// What a version still has to be told before it can go, asked one at a
/// time before the list: never inside it.
enum SubmitQuestion: Identifiable, Hashable, Sendable {
    /// A language without What's New: a suggestion to accept, or a field to
    /// write it.
    case whatsNew(StoreLocale)
    case encryption
    case ageRating(OverviewQuestion)

    /// Up to this many languages are written here; more belong on the
    /// Store Page.
    static let writtenHere = 3

    var id: String {
        switch self {
        case let .whatsNew(locale): "whatsNew.\(locale.code)"
        case .encryption: "encryption"
        case let .ageRating(question): question.id
        }
    }

    /// The questions of a version with these blockers, in order; the ones
    /// that can't be answered here aren't in it.
    static func all(blockers: [SubmissionBlocker], whatsNew rows: [WhatsNewRow], ageRating: ([AgeRatingQuestion]) -> [OverviewQuestion]) -> [SubmitQuestion] {
        blockers.flatMap { blocker -> [SubmitQuestion] in
            switch blocker {
            case let .whatsNew(missing): canAsk(missing, rows: rows) ? missing.map(SubmitQuestion.whatsNew) : []
            case .encryption: [.encryption]
            case let .ageRating(unanswered): ageRating(unanswered).map(SubmitQuestion.ageRating)
            case .build, .reviewInformation, .appCompliance, .screenshots: []
            }
        }
    }

    /// Whether the blocker is asked here.
    static func isAsked(_ blocker: SubmissionBlocker, rows: [WhatsNewRow]) -> Bool {
        switch blocker {
        case let .whatsNew(missing): canAsk(missing, rows: rows)
        case .encryption, .ageRating: true
        case .build, .reviewInformation, .appCompliance, .screenshots: false
        }
    }

    private static func canAsk(_ missing: [StoreLocale], rows: [WhatsNewRow]) -> Bool {
        let withoutSuggestion = missing.filter { locale in
            rows.contains { $0.locale == locale && $0.state == .missing }
        }
        return withoutSuggestion.count <= writtenHere
    }
}
