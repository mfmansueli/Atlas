//
//  ListingLimitUnit.swift
//  Atlas
//

import Foundation

/// What a limit counts. Only the notes for App Review are limited in
/// bytes.
enum ListingLimitUnit: Hashable, Sendable {
    case characters
    /// Characters as App Store Connect counts them in keywords: a vowel or
    /// tone sign written over a letter, as in Thai, counts as one more.
    case codeUnits
    case bytes

    func count(_ text: String) -> Int {
        switch self {
        case .characters: ListingTextMeasure.characters(in: text)
        case .codeUnits: ListingTextMeasure.codeUnits(in: text)
        case .bytes: ListingTextMeasure.utf8Bytes(in: text)
        }
    }

    /// "characters" or "bytes", for messages like "31 of 30 characters".
    var name: String {
        switch self {
        case .characters, .codeUnits: String(localized: "characters")
        case .bytes: String(localized: "bytes")
        }
    }
}
