//
//  KeywordNameMatch.swift
//  Atlas
//

import Foundation

/// Whether an app's name has a keyword in it, ignoring case, accents and
/// width: a word of the name is it or starts with it (“mood” in Moodline,
/// not “art” in Smart). A keyword of several words needs them all.
/// Languages written without spaces have no words to compare, so there the
/// keyword can be anywhere in the name.
enum KeywordNameMatch {
    static func isKeyword(_ keyword: String, inName name: String) -> Bool {
        let keyword = fold(keyword), name = fold(name)
        guard !keyword.isEmpty else { return false }
        if keyword.unicodeScalars.contains(where: isWrittenWithoutSpaces) { return name.contains(keyword) }
        let nameWords = words(in: name)
        let wanted = words(in: keyword)
        guard !wanted.isEmpty else { return name.contains(keyword) }
        return !wanted.contains { part in !nameWords.contains { $0.hasPrefix(part) } }
    }

    private static func fold(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    private static func words(in text: String) -> [String] {
        text.split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    /// Thai, Lao, Myanmar, Khmer, kana and Chinese characters.
    private static func isWrittenWithoutSpaces(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x0E00...0x0EFF, 0x1000...0x109F, 0x1780...0x17FF, 0x3040...0x30FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF, 0x20000...0x2FA1F: true
        default: false
        }
    }
}
