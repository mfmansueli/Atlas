//
//  KeywordReasonCheck.swift
//  Atlas
//

import Foundation

/// README-DS §25's rule for what an assistant says about a keyword: it says
/// what was counted (apps, ratings, words in the name) and never judges. A
/// reason that ranks a word, or gives a popularity number of its own, is
/// refused with what to write instead. Words in quotes are the keywords
/// themselves, so they're left alone.
enum KeywordReasonCheck {
    /// Words that start with these, whatever the ending.
    private static let stems = ["rank", "position", "difficult", "compet", "volume"]
    /// Words whose beginnings mean other things too (hardware, easel).
    private static let words: Set<String> = ["easy", "easier", "easiest", "easily", "hard", "harder", "hardest"]

    /// Why the texts can't be shown, or nil when they can.
    static func refusal(_ texts: [String?]) -> String? {
        let text = texts.compactMap(\.self).map(unquoted).joined(separator: ". ")
        if let word = judgement(in: text) {
            return String(
                localized: "“\(word)” judges a keyword. Say what was counted instead: apps, ratings, words in the name.",
                comment: "kind:other · an assistant's reason for a keyword is refused"
            )
        }
        guard text.firstMatch(of: /popularity[^.;\n]{0,40}\d/.ignoresCase()) != nil else { return nil }
        return String(
            localized: "Atlas adds Apple’s popularity score to the suggestion itself. Leave its number out.",
            comment: "kind:other · an assistant's reason for a keyword is refused"
        )
    }

    /// The first word that says how good or bad a keyword is.
    private static func judgement(in text: String) -> String? {
        text.split { !$0.isLetter }.first { part in
            let word = part.lowercased()
            return words.contains(word) || stems.contains(where: word.hasPrefix)
        }.map(String.init)
    }

    private static func unquoted(_ text: String) -> String {
        text.replacing(/“[^”]*”|"[^"]*"|‘[^’]*’/, with: " ")
    }
}
