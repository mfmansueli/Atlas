//
//  AgeRatingCalculatorTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// How answers add up: the highest one wins, in each country by its own
/// table (`AgeRatingTableTests` has the rows), and an override raises every
/// region.
@Suite("AgeRatingCalculator")
struct AgeRatingCalculatorTests {
    private func preview(_ answers: [AgeRatingQuestion: AgeRatingAnswer], override: AgeRating? = nil) -> AgeRatingPreview {
        AgeRatingCalculator.preview(for: AgeRatingAnswers(answers), override: override)
    }

    @Test func theHighestAnswerWinsInEachCountry() {
        let mixed = preview([.cartoonViolence: .infrequent, .medical: .frequent, .socialMedia: .affirmative])
        #expect(mixed.calculated == .sixteenPlus)
        #expect(mixed.title(in: .brazil) == "A16")
        #expect(mixed.title(in: .korea) == "15+")
        #expect(mixed.title(in: .vietnam) == "16+")
    }

    /// Messaging changes nothing globally, and Brazil's rating.
    @Test func aCountryCanMoveAlone() {
        let chat = preview([.messaging: .affirmative])
        #expect(chat.effective == .fourPlus)
        #expect(chat.title(in: .australia) == "4+")
        #expect(chat.title(in: .brazil) == "A12")
        #expect(chat.title(in: .korea) == "All")
    }

    @Test func australiaFollowsTheGlobalRatingButForItsTwoRows() {
        #expect(preview([.socialMedia: .affirmative]).title(in: .australia) == "13+")
        #expect(preview([.lootBoxes: .affirmative, .gambling: .affirmative]).title(in: .australia) == "18+")
        #expect(preview([.simulatedGambling: .frequent]).title(in: .australia) == "18+")
        #expect(preview([.simulatedGambling: .infrequent, .gambling: .affirmative]).title(in: .australia) == "R 18+")
    }

    /// Off the App Store everywhere: no regional ratings.
    @Test func graphicContentIsUnrated() {
        let graphic = preview([.graphicViolence: .infrequent, .cartoonViolence: .infrequent])
        #expect(graphic.calculated == .unrated)
        #expect(AgeRatingRegion.allCases.map { graphic.title(in: $0) } == ["Unrated", "—", "—", "—"])
    }

    @Test func anOverrideRaisesTheRatingAndTheRegions() {
        let raised = preview([.wellness: .affirmative], override: .thirteenPlus)
        #expect(raised.calculated == .ninePlus)
        #expect(raised.effective == .thirteenPlus)
        #expect(raised.title(in: .australia) == "13+")
        #expect(raised.title(in: .brazil) == "A14")
        #expect(raised.title(in: .korea) == "12+")
        #expect(raised.title(in: .vietnam) == "12+")
    }

    @Test func anOverrideBelowTheCalculatedRatingChangesNothing() {
        let web = preview([.webAccess: .affirmative], override: .thirteenPlus)
        #expect(web.effective == .sixteenPlus)
        #expect(web.title(in: .brazil) == "A16")
    }

    @Test func overridesOfferOnlyHigherRatings() {
        #expect(AgeRating.overrides(above: .fourPlus) == [.ninePlus, .thirteenPlus, .sixteenPlus, .eighteenPlus])
        #expect(AgeRating.overrides(above: .eighteenPlus).isEmpty)
    }
}
