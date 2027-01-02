//
//  IdeaField.swift
//  Atlas
//

import Foundation

/// What the app says already, for telling which of Apple's words it has: the
/// keywords as they stand, the ones App Store Connect has, the name and the
/// subtitle. Broken into words once for a whole list.
struct IdeaField: Hashable, Sendable {
    let keywords: String
    let canEdit: Bool
    let inKeywords: Set<String>
    /// Among the keywords App Store Connect has.
    let inSent: Set<String>
    let inName: Set<String>
    let inSubtitle: Set<String>

    init(keywords: String, sent: String, name: String, subtitle: String, canEdit: Bool) {
        self.keywords = keywords
        self.canEdit = canEdit
        inKeywords = Set(KeywordAnalysis.words(in: keywords))
        inSent = Set(KeywordAnalysis.words(in: sent))
        inName = Set(KeywordAnalysis.words(in: name))
        inSubtitle = Set(KeywordAnalysis.words(in: subtitle))
    }

    /// App Store search reads the three of them.
    func has(_ word: String) -> Bool {
        inKeywords.contains(word) || inName.contains(word) || inSubtitle.contains(word)
    }
}
