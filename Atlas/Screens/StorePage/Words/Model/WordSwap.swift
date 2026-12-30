//
//  WordSwap.swift
//  Atlas
//

import Foundation

/// What changes between two keywords fields: the words that leave and the
/// ones that come. Used for a suggestion and for a change in Review & Push.
struct WordSwap: Hashable, Sendable {
    let removed: [String]
    let added: [String]

    init(removed: [String], added: [String]) {
        self.removed = removed
        self.added = added
    }

    /// Nil when both have the same words, in whatever order.
    init?(from old: String, to new: String) {
        let before = Self.words(in: old), after = Self.words(in: new)
        let beforeKeys = Set(before.map(StoreSearchQuery.key)), afterKeys = Set(after.map(StoreSearchQuery.key))
        removed = before.filter { !afterKeys.contains(StoreSearchQuery.key($0)) }
        added = after.filter { !beforeKeys.contains(StoreSearchQuery.key($0)) }
        guard !removed.isEmpty || !added.isEmpty else { return nil }
    }

    /// The field's words, each once, as written.
    static func words(in keywords: String) -> [String] {
        var seen: Set<String> = []
        return keywords.split(separator: ",").compactMap { part in
            let word = part.trimmingCharacters(in: .whitespacesAndNewlines)
            return !word.isEmpty && seen.insert(StoreSearchQuery.key(word)).inserted ? word : nil
        }
    }

    /// What the suggestion's card says is there now.
    var nowText: String {
        removed.isEmpty
            ? String(localized: "Not in your keywords yet", comment: "kind:label · Check Words, a suggested word beside Now")
            : removed.formatted(.list(type: .and))
    }

    /// What the suggestion's card brings.
    var suggestedText: String {
        guard added.isEmpty else { return added.formatted(.list(type: .and)) }
        return removed.count == 1
            ? String(localized: "Without this word", comment: "kind:label · Check Words, a suggestion that only takes a word out")
            : String(localized: "Without these words", comment: "kind:label · Check Words, a suggestion that only takes words out")
    }

    /// “prompts” or “prompts” and “calm”.
    static func quoted(_ words: [String]) -> String {
        words.map { String(localized: "“\($0)”", comment: "kind:other · a keyword in quotes") }.formatted(.list(type: .and))
    }

    /// The most words Review & Push names; more are counted.
    static let namedInReview = 3

    /// "Keywords: “prompts” in place of “memories”", for the change's row.
    var reviewText: String {
        if removed.isEmpty {
            return added.count <= Self.namedInReview
                ? String(localized: "Keywords: \(Self.quoted(added)) added", comment: "kind:label · Review & Push, words added to the keywords")
                : String(localized: "Keywords: \(added.count) words added", comment: "kind:label · Review & Push, words added to the keywords")
        }
        if added.isEmpty {
            return removed.count <= Self.namedInReview
                ? String(localized: "Keywords: \(Self.quoted(removed)) removed", comment: "kind:label · Review & Push, words taken out of the keywords")
                : String(localized: "Keywords: \(removed.count) words removed", comment: "kind:label · Review & Push, words taken out of the keywords")
        }
        guard max(added.count, removed.count) <= Self.namedInReview else {
            return String(
                localized: "Keywords: \(added.count) words in place of \(removed.count)", comment: "kind:label · Review & Push, words swapped in the keywords"
            )
        }
        return String(
            localized: "Keywords: \(Self.quoted(added)) in place of \(Self.quoted(removed))", comment: "kind:label · Review & Push, words swapped in the keywords"
        )
    }
}
