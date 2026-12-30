//
//  WordFacts.swift
//  Atlas
//

import Foundation

/// What can be counted in the apps Apple shows for a word: how many there
/// are, how many have a thousand ratings or more, and how many have the
/// word in their name. Only counts: Atlas doesn't judge a word.
struct WordFacts: Hashable, Sendable {
    let word: String
    /// By number of ratings, most first.
    let apps: [StoreSearchApp]
    let date: Date

    /// "With 1,000+ ratings".
    static let manyRatings = 1000

    init(word: String, answer: StoreSearchAnswer) {
        self.word = word
        apps = answer.apps
        date = answer.date
    }

    var total: Int { apps.count }
    var withManyRatings: Int { apps.count { $0.ratingCount >= Self.manyRatings } }
    var withWordInName: Int { apps.count(where: hasWordInName) }

    func hasWordInName(_ app: StoreSearchApp) -> Bool {
        KeywordNameMatch.isKeyword(word, inName: app.name)
    }
}
