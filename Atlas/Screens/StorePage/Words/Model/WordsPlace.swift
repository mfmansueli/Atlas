//
//  WordsPlace.swift
//  Atlas
//

import Foundation

/// Where Check Words opens: a language's keywords, and what's open in it.
/// The Store Page keeps it while the page shows.
struct WordsPlace: Hashable, Sendable {
    let locale: StoreLocale
    /// ISO 3166 alpha-2; nil starts in the language's own country.
    var country: String?
    /// The word whose apps show; nil starts with the first.
    var word: String?
    var sheet: WordsSheet?
    /// What's typed in Try a Word already.
    var trying = ""
    var tab = WordsTab.yours
}
