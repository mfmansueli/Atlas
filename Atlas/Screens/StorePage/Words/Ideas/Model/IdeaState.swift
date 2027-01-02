//
//  IdeaState.swift
//  Atlas
//

import Foundation

/// What can be done with one of Apple's words.
enum IdeaState: Hashable, Sendable {
    /// The keywords App Store Connect has include it.
    case inField
    /// It's among the keywords on this Mac, not pushed yet.
    case added
    /// App Store search reads the name and the subtitle too.
    case inName
    case inSubtitle
    /// It fits, with its comma.
    case fits
    /// It needs a word taken out first.
    case needsRoom
    /// Apple has the version, so nothing changes now.
    case locked

    init(_ word: String, in field: IdeaField) {
        let parts = KeywordAnalysis.words(in: word)
        func isIn(_ words: Set<String>) -> Bool { !parts.isEmpty && parts.allSatisfy(words.contains) }
        self = if isIn(field.inKeywords) {
            isIn(field.inSent) ? .inField : .added
        } else if isIn(field.inName) {
            .inName
        } else if isIn(field.inSubtitle) {
            .inSubtitle
        } else if !field.canEdit {
            .locked
        } else {
            IdeaRoom(adding: [word], to: field.keywords).fits ? .fits : .needsRoom
        }
    }

    /// "In your field", for the words the app already has; nil for the ones
    /// with a button.
    var text: String? {
        switch self {
        case .inField: String(localized: "In your field", comment: "kind:status · Check Words, one of Apple's words is among the keywords")
        case .added: String(localized: "Added", comment: "kind:status · Check Words, one of Apple's words waits for the push")
        case .inName: String(localized: "In the app’s name", comment: "kind:status · Check Words, one of Apple's words")
        case .inSubtitle: String(localized: "In the subtitle", comment: "kind:status · Check Words, one of Apple's words")
        case .fits, .needsRoom, .locked: nil
        }
    }
}
