//
//  WordsCountriesTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The countries a language's words can be checked in, by Apple's table of
/// languages by country.
@Suite("WordsCountries")
struct WordsCountriesTests {
    private func countries(_ locale: StoreLocale, pages: Set<String>, primary: StoreLocale = .englishUS) -> WordsCountries {
        WordsCountries(locale: locale, pages: pages, primary: primary, appName: "Lumen")
    }

    @Test func aCountryWithoutItsOwnPageSeesThePrimaryLanguage() {
        let alone = countries(.englishUS, pages: ["en-US"])
        #expect(alone.first == "US")
        #expect(alone.all.contains("GB"))
        #expect(alone.note(for: "GB") == "Lumen has no English (U.K.) page, so people there see this one.")
        #expect(alone.note(for: "US") == nil)

        let both = countries(.englishUS, pages: ["en-US", "en-GB"])
        #expect(!both.all.contains("GB"), "People there see the English (U.K.) page")
        #expect(countries(.englishUK, pages: ["en-US", "en-GB"]).all.contains("GB"))
    }

    @Test func aSecondLanguageShowsWhereItsOffered() {
        let german = countries(.german, pages: ["en-US", "de-DE"])
        #expect(german.first == "DE")
        #expect(german.all.contains("AT"))
        #expect(!german.all.contains("JP"), "Japan sees the primary language, not German")
    }

    @Test func searchingByNameOrCode() {
        let all = countries(.englishUS, pages: ["en-US"])
        #expect(all.matching("gb") == ["GB"])
        #expect(all.matching("United K") == ["GB"])
        #expect(all.matching(" ") == all.all)
        #expect(all.matching("Atlantis").isEmpty)
    }

    @Test func aPageThatDoesntExistShowsNowhere() {
        #expect(!StoreLanguageTable.shows("ja", in: "JP", pages: ["en-US"], primary: "en-US"))
        #expect(StoreLanguageTable.shows("en-US", in: "JP", pages: ["en-US"], primary: "en-US"))
        #expect(StoreLanguageTable.territories(showing: "ja", pages: ["en-US"], primary: "en-US").isEmpty)
    }
}
