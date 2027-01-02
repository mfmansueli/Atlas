//
//  RoomChoiceTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Make Room…: which words it offers, and the count after the swap.
@Suite("RoomChoice")
struct RoomChoiceTests {
    private static let keywords = IdeasFixtures.keywords + ",prompts"

    private func choices(_ words: [String], keywords: String = Self.keywords) -> [RoomChoice] {
        RoomChoice.choices(adding: words, to: keywords) { IdeasFixtures.scores[$0].map(AppleAdsScore.value) ?? .none }
    }

    /// The design's: “entries” over a field of 96.
    @Test func theFourWithTheLowestScore() throws {
        let choices = choices(["entries"])
        #expect(choices.map(\.word) == ["reflection", "mindful", "memories", "gratitude"])
        #expect(choices.map(\.frees) == [11, 8, 9, 10])
        #expect(choices.map(\.count) == [93, 96, 95, 94])
        let first = try #require(choices.first)
        #expect(first.detail == "Popularity 18 · frees 11 characters")
        #expect(first.fitText == "Fits: 93 of 100")
        #expect(first.speech(position: 1, of: 4, isChosen: true) == "reflection, popularity 18, frees 11 characters, 1 of 4. Fits, 93 of 100")
        #expect(first.speech(position: 1, of: 4, isChosen: false) == "reflection, popularity 18, frees 11 characters, 1 of 4")
    }

    /// 96 and “affirmations” with its comma are 109: a word has to free 9.
    @Test func aWordThatFreesTooLittleIsntOffered() {
        #expect(choices(["affirmations"]).map(\.word) == ["reflection", "memories", "gratitude", "self care"], "The one without a score is last")
    }

    @Test func whenNoneFreesEnoughItSaysSo() throws {
        let long = String(repeating: "b", count: 40)
        let choices = choices([long])
        #expect(choices.count == 4)
        #expect(choices.allSatisfy { !$0.fits })
        #expect(choices.first?.word == "reflection", "The one that frees the most")
        #expect(try #require(choices.first).fitText == "Doesn’t fit: 126 of 100")
    }

    @Test func theOnlyWordHasNoComma() {
        #expect(choices(["entries"], keywords: "reflection").map(\.frees) == [10])
        #expect(choices(["entries"], keywords: "").isEmpty)
    }
}
