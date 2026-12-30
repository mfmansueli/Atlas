//
//  WordReading.swift
//  Atlas
//

import Foundation

/// Where a word's answer from the public search is.
enum WordReading: Hashable, Sendable {
    case reading
    /// Its turn comes in a minute, by itself.
    case waiting
    case read(WordFacts)
    case failed

    var facts: WordFacts? {
        if case let .read(facts) = self { facts } else { nil }
    }
}
