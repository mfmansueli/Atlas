//
//  WordChipState.swift
//  Atlas
//

import Foundation

/// What a word's chip says about it.
enum WordChipState: Hashable, Sendable {
    case plain
    /// Its apps show.
    case chosen
    /// A suggestion would bring it.
    case suggestedIn
    case suggestedInShown
    /// A suggestion would take it out.
    case suggestedOut

    var isChosen: Bool { self == .chosen || self == .suggestedInShown }
    var isSuggestedIn: Bool { self == .suggestedIn || self == .suggestedInShown }

    /// After the word, for VoiceOver.
    var accessibilityValue: String? {
        switch self {
        case .plain, .chosen: nil
        case .suggestedIn, .suggestedInShown: String(localized: "suggested", comment: "kind:accessibility-label · Check Words, a word a suggestion brings")
        case .suggestedOut: String(localized: "suggested to go", comment: "kind:accessibility-label · Check Words, a word a suggestion takes out")
        }
    }
}
