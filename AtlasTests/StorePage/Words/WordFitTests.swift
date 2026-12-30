//
//  WordFitTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Whether a word joins the keywords, counted as App Store Connect counts
/// the field (100 characters, the comma too).
@Suite("WordFit")
struct WordFitTests {
    private func fit(_ word: String, keywords: String = "diary,mood", name: String = "Lumen Journal", subtitle: String = "") -> WordFit {
        WordFit(word, keywords: keywords, name: name, subtitle: subtitle)
    }

    @Test func aNewWordSaysWhatTheFieldComesTo() {
        #expect(fit(" prompts ") == .fits(count: 18))
        #expect(fit("prompts", keywords: "") == .fits(count: 7), "The first has no comma")
        #expect(fit("prompts").canAdd)
        #expect(fit("prompts").text == "Fits: 18 of 100 with the comma.")
    }

    @Test func everyScriptCountsByCharacter() {
        #expect(fit("日記", keywords: "") == .fits(count: 2))
    }

    @Test func aWordThatGoesOverSaysByHowMuch() {
        let full = String(repeating: "a", count: 95)
        #expect(fit("prompts", keywords: full) == .tooLong(over: 3))
        #expect(!fit("prompts", keywords: full).canAdd)
        #expect(fit("prompts", keywords: full).isProblem)
        #expect(fit("four", keywords: full) == .fits(count: 100))
    }

    @Test func aWordThatAddsNothingCantBeAdded() {
        #expect(fit("Mood") == .alreadyThere)
        #expect(fit("journal") == .inNameOrSubtitle)
        #expect(fit("one,two") == .several)
        #expect(fit("  ") == .empty)
        #expect(fit("  ").text == nil)
    }

    @Test func addingTidiesTheEndOnly() {
        #expect(WordFit.adding("prompts", to: "diary, mood, ") == "diary, mood,prompts")
        #expect(WordFit.adding(" prompts", to: "") == "prompts")
    }
}
