//
//  AgeRatingTerritoryValuesTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Apple's own rating per country: what "Everywhere else" is, the countries
/// that differ, and how it changes the ratings an override offers.
@Suite("Age rating · Apple's values per country")
struct AgeRatingTerritoryValuesTests {
    private let apple = AgeRatingTerritoryValues(values: [
        "USA": "NINE_PLUS", "ITA": "NINE_PLUS", "FRA": "EIGHTEEN_PLUS", "BRA": "TWELVE_PLUS", "KOR": "ALL", "VNM": "ZERO_ZERO", "AUS": "NINE_PLUS",
    ])

    private func values(_ answers: [AgeRatingQuestion: AgeRatingAnswer], current: String?) -> AgeRatingValues {
        var values = AgeRatingValues(answers: AgeRatingAnswers(answers), currentRating: current)
        for (question, answer) in answers { values.apiValues[question.apiKey] = answer.apiValue }
        return values
    }

    @Test func everywhereElseIsTheUsualRatingAndTheRestAreNamed() {
        #expect(apple.everywhereElse == "NINE_PLUS")
        #expect(apple.exceptions.map(\.territoryID) == ["FRA"])
        #expect(apple.exceptions.first?.title == "18+")
        #expect(apple.title(in: .brazil) == "12+")
        #expect(apple.title(in: .korea) == "All")
        #expect(apple.title(in: .vietnam) == "00+")
        #expect(AgeRatingTerritoryValues(values: [:]).everywhereElse == nil)
    }

    @Test(arguments: [("L", "L"), ("ONE_PLUS", "1+"), ("TWELVE_PLUS", "12+"), ("SEVENTEEN_PLUS", "17+"), ("TWENTY_ONE_PLUS", "21+"), ("NEW", "NEW")])
    func readsEveryValueOfApples(_ value: String, title: String) {
        #expect(AgeRatingTerritoryValues.title(value) == title)
    }

    /// Atlas says 9+ where Apple says 4+: 9+ is still a choice.
    @Test func anOverrideStartsAboveApplesLowerRating() {
        let saved = values([.wellness: .affirmative], current: "4+")
        #expect(saved.preview.calculated == .ninePlus)
        #expect(saved.overrideChoices == [.ninePlus, .thirteenPlus, .sixteenPlus, .eighteenPlus])
        var edited = saved
        edited.answers[.webAccess] = .affirmative
        #expect(!edited.hasSavedAnswers)
        #expect(edited.overrideChoices == [.eighteenPlus], "Apple's rating is for other answers")
    }

    @Test func theOverrideInUseIsAlwaysAChoice() {
        var saved = values([.webAccess: .affirmative], current: "16+")
        saved.override = .thirteenPlus
        #expect(saved.overrideChoices == [.thirteenPlus, .eighteenPlus])
    }
}
