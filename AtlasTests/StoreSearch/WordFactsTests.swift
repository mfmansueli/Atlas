//
//  WordFactsTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// What's counted for a word: apps, ratings, and the word in the name.
@Suite("WordFacts")
struct WordFactsTests {
    @Test func countsAreOfTheAppsThatCame() {
        let facts = WordFacts(word: "mood", answer: StoreSearchFixtures.answer([
            (name: "Daybook", ratings: 212_000), (name: "Moodline", ratings: 1000), (name: "Smooth", ratings: 999), (name: "Feel: Mood Log", ratings: 0),
        ]))
        #expect(facts.total == 4)
        #expect(facts.withManyRatings == 2, "1,000 counts, 999 doesn't")
        #expect(facts.withWordInName == 2)
    }

    @Test(arguments: [
        ("mood", "Moodline", true), ("mood", "Smooth", false), ("art", "Smart Sketch", false), ("art", "Art & Craft", true),
        ("self care", "Self-Care Journal", true), ("self care", "Care for Yourself", false), ("cafe", "Café Finder", true),
        ("MOOD", "mood log", true), ("日記", "毎日の日記帳", true), ("日記", "メモ", false), ("", "Anything", false),
    ])
    func theWordIsLookedForAtTheStartOfTheNamesWords(word: String, name: String, isThere: Bool) {
        #expect(KeywordNameMatch.isKeyword(word, inName: name) == isThere, "\(word) in \(name)")
    }
}
