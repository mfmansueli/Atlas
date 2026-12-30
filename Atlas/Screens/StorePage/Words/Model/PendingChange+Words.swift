//
//  PendingChange+Words.swift
//  Atlas
//

import Foundation

extension PendingChange {
    /// "Keywords: “prompts” in place of “memories”" on the Review & Push
    /// row of a language's keywords, whose whole old and new text would be
    /// two long lines that look the same. Nil for every other change, and
    /// for keywords written for the first time.
    var wordsText: String? {
        guard section == .storePage, id.hasSuffix(".\(ListingField.keywords.rawValue)"), !oldValue.isEmpty, !newValue.isEmpty else { return nil }
        return WordSwap(from: oldValue, to: newValue)?.reviewText
    }
}
