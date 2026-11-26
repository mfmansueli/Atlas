//
//  ScreenshotsTopModelTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The top of Screenshots (board 93A): the blue estimate, Accept n in the
/// open language, Accept All Languages with its total, and Pro's gate for
/// more than one language.
@Suite("ScreenshotsTopModel")
struct ScreenshotsTopModelTests {
    private let english = StoreLocale.englishUS
    private let german = StoreLocaleCatalog.locale(code: "de-DE") ?? .englishUS
    private let french = StoreLocaleCatalog.locale(code: "fr-FR") ?? .englishUS

    private func model(english: Int, german: Int, current: StoreLocale? = nil, showsAll: Bool = false, acceptsRightAway: Bool = false) -> ScreenshotsTopModel {
        let bar = LanguageBarModel(
            entries: [
                LanguageBarEntry(locale: self.english, count: english),
                LanguageBarEntry(locale: self.german, count: german),
                LanguageBarEntry(locale: french, count: 0),
            ],
            current: current ?? self.english,
            acceptsRightAway: acceptsRightAway
        )
        return ScreenshotsTopModel(bar: bar, showsAllLanguages: showsAll)
    }

    @Test func theSentenceIsTheSections() {
        #expect(ScreenshotsTopModel.sentence == "Images people swipe through on the App Store, per language and device.")
    }

    @Test func countsEveryLanguagesSuggestions() {
        let top = model(english: 2, german: 8)
        #expect(top.hereCount == 2)
        #expect(top.totalCount == 10)
        #expect(top.languageCount == 2)
        #expect(top.estimateText == "10 suggestions · about 5 min")
        #expect(top.estimateAccessibilityText == "10 suggestions, about 5 minutes to review")
    }

    @Test func noEstimateWithNothingToReview() {
        let top = model(english: 0, german: 0)
        #expect(top.estimateText == nil)
        #expect(top.acceptAllTitle == "All Languages Reviewed")
        #expect(!top.acceptAllIsPrimary)
        #expect(!top.showsAcceptHere)
    }

    @Test func acceptHereNamesTheOpenLanguage() {
        let top = model(english: 2, german: 3, current: german)
        #expect(top.showsAcceptHere)
        #expect(top.acceptHereTitle == "Accept 3 in German")
        #expect(model(english: 2, german: 3).acceptHereTitle == "Accept 2 in English")
    }

    @Test func noAcceptHereOnAllLanguagesOrWithoutSuggestionsHere() {
        #expect(!model(english: 2, german: 3, showsAll: true).showsAcceptHere)
        #expect(!model(english: 0, german: 3).showsAcceptHere)
    }

    @Test func acceptAllIsPrimaryWithItsTotal() {
        let top = model(english: 2, german: 8)
        #expect(top.acceptAllTitle == "Accept All Languages")
        #expect(top.acceptAllIsPrimary)
        #expect(top.acceptAllAccessibilityText == "Accept all languages: 10 suggestions in 2 languages, shows them first")
    }

    @Test func moreThanOneLanguageNeedsPro() {
        let top = model(english: 2, german: 8)
        #expect(top.acceptAllNeedsPro)
        #expect(top.paywall == .acceptAllLanguages(suggestions: 10, languages: 2))
        #expect(!model(english: 0, german: 3).acceptAllNeedsPro)
    }

    @Test func acceptsRightAwayLineOnlyWhileSomethingWaits() {
        #expect(model(english: 2, german: 0, acceptsRightAway: true).showsAcceptsRightAway)
        #expect(!model(english: 0, german: 0, acceptsRightAway: true).showsAcceptsRightAway)
        #expect(!model(english: 2, german: 0).showsAcceptsRightAway)
    }
}
