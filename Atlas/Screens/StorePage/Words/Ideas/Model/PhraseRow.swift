//
//  PhraseRow.swift
//  Atlas
//

import Foundation

/// A phrase from Apple: the words of it the app already has in its name,
/// subtitle or keywords, and the ones it doesn't.
struct PhraseRow: Identifiable, Hashable, Sendable {
    /// The words Apple asks to leave out of the keywords.
    /// https://developer.apple.com/app-store/search/
    static let leftOut: Set<String> = ["the", "to", "app"]

    let phrase: String
    let score: AppleAdsScore
    let had: [String]
    /// The words to add.
    let missing: [String]
    /// Words it needs that Apple asks to leave out.
    let skipped: [String]
    let state: PhraseState

    var id: String { StoreSearchQuery.key(phrase) }

    init(_ phrase: String, score: AppleAdsScore, in field: IdeaField) {
        self.phrase = phrase
        self.score = score
        var seen: Set<String> = []
        let words = KeywordAnalysis.words(in: phrase).filter { seen.insert($0).inserted }
        had = words.filter(field.has)
        let others = words.filter { !field.has($0) }
        skipped = others.filter(Self.leftOut.contains)
        missing = others.filter { !Self.leftOut.contains($0) }
        state = if missing.isEmpty {
            .nothingToAdd
        } else if !field.canEdit {
            .locked
        } else {
            IdeaRoom(adding: missing, to: field.keywords).fits ? .fits : .needsRoom
        }
    }

    /// Under the phrase: You have “mood”.
    var text: String? {
        if missing.isEmpty, skipped.isEmpty {
            return had.count == 2
                ? String(localized: "You have both words", comment: "kind:description · Check Words, under a phrase from Apple")
                : String(localized: "You have all its words", comment: "kind:description · Check Words, under a phrase from Apple")
        }
        if missing.isEmpty {
            return String(localized: "Apple asks to leave out \(WordSwap.quoted(skipped))", comment: "kind:description · Check Words, under a phrase from Apple")
        }
        let have = had.isEmpty ? nil : String(localized: "You have \(WordSwap.quoted(had))", comment: "kind:description · Check Words, under a phrase from Apple")
        // The button names one word; more are said here.
        let needs = missing.count > 1
            ? String(localized: "Needs \(WordSwap.quoted(missing))", comment: "kind:description · Check Words, under a phrase from Apple") : nil
        let parts = [have, needs].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// Add “tracker”, or Add 2 Words.
    var addTitle: String {
        missing.count == 1
            ? String(localized: "Add \(WordSwap.quoted(missing))", comment: "kind:button · Check Words, the word a phrase still needs")
            : String(localized: "Add \(missing.count) Words", comment: "kind:button · Check Words, the words a phrase still needs")
    }

    /// "mood tracker, popularity 54. You have “mood”. Add “tracker”".
    var speech: String {
        let name = [phrase, score.ideaSpeech].compactMap(\.self).joined(separator: ", ")
        let action: String? = switch state {
        case .nothingToAdd: PhraseState.nothingToAddText
        case .fits: addTitle
        case .needsRoom: String(localized: "Doesn’t fit. Make room", comment: "kind:accessibility-label · Check Words, a phrase from Apple")
        case .locked: nil
        }
        return [name, text, action].compactMap(\.self).joined(separator: ". ")
    }

    static func inOrder(_ rows: [PhraseRow]) -> [PhraseRow] {
        rows.enumerated().sorted { lhs, rhs in
            let left = lhs.element.score.points, right = rhs.element.score.points
            return left == right ? lhs.offset < rhs.offset : left > right
        }.map(\.element)
    }
}
