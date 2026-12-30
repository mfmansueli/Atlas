//
//  WordSwapTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// What changes between two keywords fields, and how it's said.
@MainActor
@Suite("WordSwap")
struct WordSwapTests {
    @Test func theFieldsWordsOnceEach() {
        #expect(WordSwap.words(in: "diary, mood,,Mood ,self care,") == ["diary", "mood", "self care"])
        #expect(WordSwap.words(in: " ") == [])
    }

    @Test func aSwapIsWhatLeavesAndWhatComes() {
        #expect(WordSwap(from: "diary,mood,memories", to: "prompts,diary,mood") == WordSwap(removed: ["memories"], added: ["prompts"]))
        #expect(WordSwap(from: "diary,mood", to: "Mood,diary") == nil, "The order says nothing")
    }

    @Test(arguments: [
        ("a,b", "a,c", "Keywords: “c” in place of “b”"), ("a", "a,c", "Keywords: “c” added"), ("a,b", "a", "Keywords: “b” removed"),
        ("a", "a,b,c,d,e", "Keywords: 4 words added"), ("a,b,c,d,e", "a", "Keywords: 4 words removed"),
        ("a,b", "c,d,e,f", "Keywords: 4 words in place of 2"),
    ])
    func theReviewRowNamesAFewAndCountsMany(old: String, new: String, text: String) throws {
        #expect(try #require(WordSwap(from: old, to: new)).reviewText == text)
    }

    @Test func theCardSaysWhatIsThereAndWhatComes() {
        let swap = WordSwap(removed: ["memories"], added: ["prompts", "calm"])
        #expect(swap.nowText == "memories")
        #expect(swap.suggestedText.contains("prompts") && swap.suggestedText.contains("calm"))
        #expect(WordSwap(removed: [], added: ["prompts"]).nowText == "Not in your keywords yet")
        #expect(WordSwap(removed: ["journal"], added: []).suggestedText == "Without this word")
        #expect(WordSwap(removed: ["journal", "mood"], added: []).suggestedText == "Without these words")
    }

    @Test func toastsSayNothingIsSent() {
        #expect(WordsViewModel.acceptedText(WordSwap(removed: ["memories"], added: ["prompts"])) == "Swapped “memories” for “prompts”. Nothing is sent yet.")
        #expect(WordsViewModel.acceptedText(WordSwap(removed: [], added: ["prompts"])) == "Added “prompts”. Nothing is sent yet.")
        #expect(WordsViewModel.acceptedText(WordSwap(removed: ["mood"], added: [])) == "Removed “mood”. Nothing is sent yet.")
    }
}
