//
//  PhraseState.swift
//  Atlas
//

import Foundation

/// What can be done with a phrase from Apple.
enum PhraseState: Hashable, Sendable {
    /// The app has every word of it.
    case nothingToAdd
    /// The words it needs fit, with their commas.
    case fits
    case needsRoom
    /// Apple has the version, so nothing changes now.
    case locked

    static var nothingToAddText: String {
        String(localized: "Nothing to add", comment: "kind:status · Check Words, the app has every word of a phrase")
    }
}
