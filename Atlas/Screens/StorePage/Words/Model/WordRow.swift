//
//  WordRow.swift
//  Atlas
//

import Foundation

/// One of the listing's words in the table.
struct WordRow: Identifiable, Hashable, Sendable {
    /// As it's written in the field.
    let word: String
    let reading: WordReading
    let score: AppleAdsScore

    /// What tells it from the others (`StoreSearchQuery.key`).
    var id: String { StoreSearchQuery.key(word) }

    /// By popularity, the words without a score last; words that are even
    /// keep the field's order.
    static func byPopularity(_ rows: [WordRow]) -> [WordRow] {
        rows.enumerated().sorted { lhs, rhs in
            let left = lhs.element.points, right = rhs.element.points
            return left == right ? lhs.offset < rhs.offset : left > right
        }.map(\.element)
    }

    private var points: Int {
        if case let .value(score) = score { score } else { 0 }
    }
}
