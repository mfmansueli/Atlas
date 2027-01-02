//
//  IdeaRoom.swift
//  Atlas
//

import Foundation

/// How much of the field some words take, counted as App Store Connect does,
/// each with its comma.
struct IdeaRoom: Hashable, Sendable {
    /// The field's count with the words in it.
    let count: Int
    /// What the words take, commas included.
    let needed: Int
    /// What the field has left now; under zero when it's over already.
    let left: Int

    init(adding words: [String], to keywords: String) {
        let limit = KeywordAnalysis.limit, now = limit.count(keywords)
        count = limit.count(words.reduce(keywords) { WordFit.adding($1, to: $0) })
        needed = count - now
        left = limit.maximum - now
    }

    var fits: Bool { count <= KeywordAnalysis.limit.maximum }
}
