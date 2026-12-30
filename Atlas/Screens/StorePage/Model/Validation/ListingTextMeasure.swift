//
//  ListingTextMeasure.swift
//  Atlas
//

import Foundation

/// How App Store Connect measures listing text.
///
/// - Characters are Swift `Character`s (extended grapheme clusters), so
///   "é", "日" and "👍🏽" each count once. That's what App Store Connect's own
///   counters show for listing text, including CJK and Arabic.
/// - Keywords are limited in UTF-16 code units: "é" and "日" count once, a
///   Thai or Hindi vowel sign counts apart from its letter, and most emoji
///   count twice. App Store Connect's own counter shows it (checked Dec 30,
///   2026: 27 Thai letters with 7 signs leave 66 of 100, 40 Japanese
///   characters leave 60), though its help says bytes.
/// - App Review's notes are limited in UTF-8 bytes: accented letters cost 2.
enum ListingTextMeasure {
    static func characters(in text: String) -> Int {
        text.count
    }

    static func codeUnits(in text: String) -> Int {
        text.utf16.count
    }

    static func utf8Bytes(in text: String) -> Int {
        text.utf8.count
    }
}
