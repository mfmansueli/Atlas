//
//  ReviewCrashMentions.swift
//  Atlas
//

import Foundation

/// Whether a review talks about the app crashing or closing by itself, in
/// the languages reviews come in most. Words, not meaning: a review that
/// says "no crashes" counts too, so it's a pointer, not a verdict.
///
/// Words in scripts with spaces match whole ("trava", never "travail");
/// one ending in `*` takes any ending ("crash*": crashes, crashing,
/// crashou). Japanese, Korean and Chinese words match anywhere in the text,
/// since those languages don't put a space after a word.
enum ReviewCrashMentions {
    static let words = [
        // English
        "crash*", "keeps closing", "closes itself", "shuts down", "freezes", "freezing", "force close", "force closes",
        // Portuguese, Spanish, Italian
        "trava", "travou", "travando", "travar", "travado", "travament*", "fecha sozinho", "fechando sozinho", "se cierra",
        "se bloquea", "si chiude", "si blocca",
        // German, French, Dutch
        "stürzt ab", "absturz*", "abstürz*", "abgestürzt", "plante", "se ferme", "loopt vast", "sluit af",
        // Japanese, Korean, Chinese
        "落ちる", "落ちます", "クラッシュ", "강제 종료", "튕", "闪退", "崩溃", "閃退",
    ]

    static func mentionsCrash(_ review: AppReview) -> Bool {
        mentionsCrash(in: review.title + " " + review.body)
    }

    static func mentionsCrash(in text: String) -> Bool {
        let lowered = text.lowercased()
        return words.contains { matches($0, in: lowered) }
    }

    /// Whether `word` is in `text`: whole for a word with spaces around it
    /// in its language, with any ending for a stem (`*`), anywhere for
    /// Japanese, Korean and Chinese.
    private static func matches(_ word: String, in text: String) -> Bool {
        let isStem = word.hasSuffix("*")
        let needle = isStem ? String(word.dropLast()) : word
        guard needle.unicodeScalars.allSatisfy({ !isUnspaced($0) }) else { return text.contains(needle) }
        var searchStart = text.startIndex
        while let found = text.range(of: needle, range: searchStart..<text.endIndex) {
            let startsWord = found.lowerBound == text.startIndex || !isWordCharacter(text[text.index(before: found.lowerBound)])
            let endsWord = isStem || found.upperBound == text.endIndex || !isWordCharacter(text[found.upperBound])
            if startsWord, endsWord { return true }
            searchStart = text.index(after: found.lowerBound)
        }
        return false
    }

    private static func isWordCharacter(_ character: Character) -> Bool {
        character.isLetter || character.isNumber
    }

    /// Han, kana and Hangul: scripts whose words aren't set off by spaces.
    private static func isUnspaced(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x3040...0x30FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xAC00...0xD7AF, 0x1100...0x11FF, 0x3130...0x318F: true
        default: false
        }
    }
}
