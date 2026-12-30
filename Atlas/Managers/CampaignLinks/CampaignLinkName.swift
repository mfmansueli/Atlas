//
//  CampaignLinkName.swift
//  Atlas
//

import Foundation

/// The rules for a campaign link's name (README-DS §23). Apple calls it the
/// campaign's name and carries it in the link as `ct`: up to 30 letters,
/// digits, spaces and some signs, with no space first or last.
enum CampaignLinkName {
    static let limit = 30
    /// The signs Apple lists beside letters, digits and spaces.
    static let signs = Set("[]/\\-~+=<>:;,._'\"*&$%#@?!|{}()")

    /// What the field keeps while the person types: no space first, and
    /// nothing after the 30th character. Curly quotes and long dashes, which
    /// macOS puts in by itself, become the plain ones Apple takes.
    static func typed(_ text: String) -> String {
        let plain = text.map { character -> Character in
            switch character {
            case "‘", "’": "'"
            case "“", "”": "\""
            case "–", "—": "-"
            case "\n", "\t": " "
            default: character
            }
        }
        return String(plain.drop { $0 == " " }.prefix(limit))
    }

    /// The name as it goes in the link: trimmed, without a complaint.
    static func cleaned(_ text: String) -> String {
        var name = typed(text)
        while name.last == " " { name.removeLast() }
        return name
    }

    /// The first character Apple doesn't take; nil when all are fine.
    static func refused(in text: String) -> Character? {
        text.first { !isAllowed($0) }
    }

    /// Said under the field while typing; nil when the name is fine or
    /// still empty.
    static func problem(_ text: String) -> String? {
        guard let character = refused(in: text) else { return nil }
        if character.isLetter {
            return String(
                localized: "Apple doesn’t take “\(String(character))” here. Use letters A to Z, without accents.",
                comment: "kind:error · New campaign link, under the name"
            )
        }
        return String(
            localized: "Apple doesn’t take “\(String(character))” here. Use letters, numbers and plain signs.",
            comment: "kind:error · New campaign link, under the name"
        )
    }

    /// "Instagram bio" and "instagram bio" are one link.
    static func key(_ text: String) -> String {
        cleaned(text).lowercased()
    }

    private static func isAllowed(_ character: Character) -> Bool {
        guard character.isASCII else { return false }
        return character.isLetter || character.isNumber || character == " " || signs.contains(character)
    }
}
