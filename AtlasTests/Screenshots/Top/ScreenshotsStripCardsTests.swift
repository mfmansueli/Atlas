//
//  ScreenshotsStripCardsTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Screenshots' language strip (board 93A): All Languages first, then each
/// language in the page's order, with its state and colour.
@Suite("ScreenshotsStripCards")
struct ScreenshotsStripCardsTests {
    private let english = StoreLocale.englishUS
    private let german = StoreLocaleCatalog.locale(code: "de-DE") ?? .englishUS
    private let french = StoreLocaleCatalog.locale(code: "fr-FR") ?? .englishUS
    private let japanese = StoreLocaleCatalog.locale(code: "ja") ?? .englishUS

    private var languages: [ScreenshotsStripLanguage] {
        [
            ScreenshotsStripLanguage(locale: english, suggested: 2, notPushed: 1),
            ScreenshotsStripLanguage(locale: german, notPushed: 3),
            ScreenshotsStripLanguage(locale: french),
            ScreenshotsStripLanguage(locale: japanese, usesPrimary: true),
        ]
    }

    @Test func allLanguagesComesFirstThenThePagesOrder() {
        let items = ScreenshotsStripCards.items(languages: languages, primaryName: english.name)
        #expect(items.map(\.id) == [.allLanguages, .language(english), .language(german), .language(french), .language(japanese)])
        #expect(items.first?.title == "All Languages")
        #expect(items.first?.systemImage == "globe")
        #expect(items.first?.regionCode == nil)
        #expect(items.dropFirst().map(\.title) == [english.name, german.name, french.name, japanese.name])
    }

    @Test func identifiersAreAllAndTheLocaleCodes() {
        let items = ScreenshotsStripCards.items(languages: languages, primaryName: english.name)
        #expect(items.compactMap(\.identifier) == ["all", english.code, german.code, french.code, japanese.code])
        #expect(ScreenshotsStripCard.allLanguages.identifier == "all")
        #expect(ScreenshotsStripCard.language(german).identifier == "de-DE")
    }

    @Test func languagesShowTheirFlag() {
        let items = ScreenshotsStripCards.items(languages: languages, primaryName: english.name)
        #expect(items.dropFirst().map(\.regionCode) == [english.regionCode, german.regionCode, french.regionCode, japanese.regionCode])
    }

    @Test func allLanguagesCountsEverySuggestion() {
        let items = ScreenshotsStripCards.items(
            languages: [ScreenshotsStripLanguage(locale: english, suggested: 2), ScreenshotsStripLanguage(locale: german, suggested: 6)],
            primaryName: english.name
        )
        #expect(items.first?.status == "8 suggested")
        #expect(items.first?.tone == .ai)
    }

    @Test func allLanguagesSaysSideBySideWithNothingSuggested() {
        let status = ScreenshotsStripCards.allLanguagesStatus(suggested: 0)
        #expect(status.text == "Side by side")
        #expect(status.tone == .neutral)
    }

    @Test func eachLanguageSaysItsStateInItsColour() {
        let items = ScreenshotsStripCards.items(languages: languages, primaryName: english.name)
        let languageCards = items.dropFirst()
        #expect(languageCards.map(\.status) == ["2 suggested", "3 not pushed", "On the App Store", "Uses English (U.S.)"])
        #expect(languageCards.map(\.tone) == [.ai, .accent, .neutral, .neutral])
    }

    @Test func suggestionsComeBeforeChangesNotPushed() {
        let status = ScreenshotsStripCards.status(
            of: ScreenshotsStripLanguage(locale: german, suggested: 1, notPushed: 4, usesPrimary: true), primaryName: english.name
        )
        #expect(status == ScreenshotsStripStatus(text: "1 suggested", tone: .ai))
    }

    @Test func changesNotPushedComeBeforeUsingThePrimaryLanguage() {
        let status = ScreenshotsStripCards.status(
            of: ScreenshotsStripLanguage(locale: german, notPushed: 2, usesPrimary: true), primaryName: english.name
        )
        #expect(status == ScreenshotsStripStatus(text: "2 not pushed", tone: .accent))
    }

    @Test func theAccentToneIsTheAccentText() {
        #expect(PageCardTone.accent.color == Palette.accentText)
    }
}
