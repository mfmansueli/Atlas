//
//  WordsReadKey.swift
//  Atlas
//

import Foundation

/// What Check Words needs answers for; a new one asks again.
struct WordsReadKey: Hashable, Sendable {
    let country: String
    let words: [String]
    let attempts: Int
    /// The Apple Ads account, so connecting one asks for its scores.
    let account: Int64?
}
