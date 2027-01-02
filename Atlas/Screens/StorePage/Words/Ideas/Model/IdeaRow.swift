//
//  IdeaRow.swift
//  Atlas
//

import Foundation

/// One of the words Apple suggests, in the table.
struct IdeaRow: Identifiable, Hashable, Sendable {
    let word: String
    let score: AppleAdsScore
    let state: IdeaState

    /// What App Review could reject in it, for the rows that show.
    var issue: String? { StoreTextGuidelineCheck.issues(in: word, for: .keywords).first?.message }

    var id: String { StoreSearchQuery.key(word) }

    private var wordAndScore: String { [word, score.ideaSpeech].compactMap(\.self).joined(separator: ", ") }

    /// "journal, popularity 62, in your field", for VoiceOver; only the word
    /// and its score when the app doesn't have it.
    var factsSpeech: String {
        let word = wordAndScore
        return switch state {
        case .inField: String(localized: "\(word), in your field", comment: "kind:accessibility-label · Check Words, one of Apple's words and its popularity")
        case .added: String(localized: "\(word), added, not pushed", comment: "kind:accessibility-label · Check Words, one of Apple's words and its popularity")
        case .inName: String(localized: "\(word), in the app’s name", comment: "kind:accessibility-label · Check Words, one of Apple's words and its popularity")
        case .inSubtitle: String(localized: "\(word), in the subtitle", comment: "kind:accessibility-label · Check Words, one of Apple's words and its popularity")
        case .fits, .needsRoom, .locked: word
        }
    }

    /// The same in the words' table, with what its button does:
    /// "notebook, popularity 49, not in your field. Add".
    var speech: String {
        let word = wordAndScore
        let text = switch state {
        case .inField, .added, .inName, .inSubtitle: factsSpeech
        case .fits: String(localized: "\(word), not in your field. Add", comment: "kind:accessibility-label · Check Words, one of Apple's words and its popularity")
        case .needsRoom: String(localized: "\(word), doesn’t fit. Make room", comment: "kind:accessibility-label · Check Words, one of Apple's words and its popularity")
        case .locked: String(localized: "\(word), not in your field", comment: "kind:accessibility-label · Check Words, one of Apple's words and its popularity")
        }
        return [text, issue].compactMap(\.self).joined(separator: ". ")
    }

    /// By the country's score, highest first; the words without one keep
    /// Apple's own order after them.
    static func inOrder(_ rows: [IdeaRow]) -> [IdeaRow] {
        rows.enumerated().sorted { lhs, rhs in
            let left = lhs.element.score.points, right = rhs.element.score.points
            return left == right ? lhs.offset < rhs.offset : left > right
        }.map(\.element)
    }
}
