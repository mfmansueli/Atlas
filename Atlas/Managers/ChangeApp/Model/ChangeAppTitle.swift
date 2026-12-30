//
//  ChangeAppTitle.swift
//  Atlas
//

import Foundation

/// The words of a change, as a sheet's title and as its branch: “Show the
/// Free Week in Onboarding” and `atlas/free-week-onboarding`.
enum ChangeAppTitle {
    /// Words a title keeps in lower case unless they come first.
    static let smallWords: Set = ["a", "an", "and", "as", "at", "by", "for", "from", "in", "into", "of", "on", "or", "the", "to", "with"]
    /// Words a branch name leaves out: the verbs every change starts with.
    static let branchSkipped: Set = ["show", "add", "make", "change", "fix", "use", "let", "put", "set"]
    /// The words a branch keeps, at most.
    static let branchWords = 3

    /// Apple's title case for English: every word capitalized but the
    /// small ones after the first; words with a capital of their own
    /// (“iCloud”, “OnboardingView”) stay as they are.
    static func titleCased(_ text: String) -> String {
        let words = text.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        return words.enumerated().map { index, word in
            if index > 0, smallWords.contains(word.lowercased()) { return word.lowercased() }
            guard let first = word.first, !word.contains(where: \.isUppercase) else { return word }
            return first.uppercased() + word.dropFirst()
        }
        .joined(separator: " ")
    }

    /// `atlas/free-week-onboarding`: up to three of the title's words,
    /// lower case, without small words and leading verbs; `taken` names
    /// branches already made, so a second one ends in -2.
    static func branch(for title: String, taken: Set<String> = []) -> String {
        let folded = title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).lowercased()
        let words = folded.split { !$0.isLetter && !$0.isNumber }.map(String.init)
            .filter { !smallWords.contains($0) && !branchSkipped.contains($0) }
        let slug = words.prefix(branchWords).joined(separator: "-")
        let base = ClaudeCodePermissions.changeAppBranchPrefix + (slug.isEmpty ? "change" : slug)
        guard taken.contains(base) else { return base }
        var number = 2
        while taken.contains("\(base)-\(number)") { number += 1 }
        return "\(base)-\(number)"
    }
}
