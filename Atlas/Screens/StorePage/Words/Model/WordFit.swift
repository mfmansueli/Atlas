//
//  WordFit.swift
//  Atlas
//

import Foundation

/// Whether a word can join the keywords, and what it leaves of the field.
enum WordFit: Hashable, Sendable {
    case empty
    /// The field's count with the word and its comma.
    case fits(count: Int)
    /// By how much the field would go over.
    case tooLong(over: Int)
    case alreadyThere
    /// The name or the subtitle has it, and App Store search reads those.
    case inNameOrSubtitle
    /// Several words with a comma between them.
    case several

    init(_ word: String, keywords: String, name: String, subtitle: String) {
        let word = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty else {
            self = .empty
            return
        }
        guard !word.contains(",") else {
            self = .several
            return
        }
        let added = Self.adding(word, to: keywords)
        let count = KeywordAnalysis.limit.count(added), over = count - KeywordAnalysis.limit.maximum
        let state = KeywordAnalysis(keywords: added, name: name, subtitle: subtitle).tokens.last?.state
        self = switch state {
        case .duplicate: .alreadyThere
        case .inNameOrSubtitle: .inNameOrSubtitle
        case .useful where over > 0, nil where over > 0: .tooLong(over: over)
        case .useful, nil: .fits(count: count)
        }
    }

    /// The keywords with `word` after the last one: a comma, no space.
    static func adding(_ word: String, to keywords: String) -> String {
        let word = word.trimmingCharacters(in: .whitespacesAndNewlines)
        var kept = keywords.trimmingCharacters(in: .whitespacesAndNewlines)
        while kept.hasSuffix(",") {
            kept = String(kept.dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return kept.isEmpty ? word : "\(kept),\(word)"
    }

    /// The keywords without any copy of `word`, the rest as typed.
    static func removing(_ word: String, from keywords: String) -> String {
        let key = StoreSearchQuery.key(word)
        return keywords.split(separator: ",").filter { StoreSearchQuery.key(String($0)) != key }.joined(separator: ",")
    }

    var canAdd: Bool {
        if case .fits = self { true } else { false }
    }

    var isProblem: Bool {
        switch self {
        case .tooLong, .several: true
        case .empty, .fits, .alreadyThere, .inNameOrSubtitle: false
        }
    }

    var text: String? {
        let limit = KeywordAnalysis.limit.maximum
        return switch self {
        case .empty: nil
        case let .fits(count): String(localized: "Fits: \(count) of \(limit) with the comma.", comment: "kind:note · Try a Word")
        case let .tooLong(over): String(localized: "Too long: \(over) over the \(limit). Take a word out first.", comment: "kind:error · Try a Word")
        case .alreadyThere: String(localized: "It’s one of your words already.", comment: "kind:note · Try a Word")
        case .inNameOrSubtitle:
            String(localized: "It’s in the name or subtitle, which App Store search reads too.", comment: "kind:note · Try a Word")
        case .several: String(localized: "One word at a time, without commas.", comment: "kind:error · Try a Word")
        }
    }
}
