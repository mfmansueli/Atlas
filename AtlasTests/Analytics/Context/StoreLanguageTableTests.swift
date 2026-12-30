//
//  StoreLanguageTableTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Apple's table of App Store languages, one country at least per region.
@Suite("Analytics · the languages of each App Store")
struct StoreLanguageTableTests {
    /// Apple's page has no row for Bangladesh and Samoa, which Atlas's own
    /// list of countries has: nothing is said about their languages.
    @Test func itHasTheCountriesAtlasKnows() {
        let missing = TerritoryCatalog.standard.territories.map(\.alpha2).filter { StoreLanguageTable.codes(in: $0).isEmpty }
        #expect(Set(missing) == ["BD", "WS"])
    }

    // Americas

    @Test func brazilAndTheUnitedStates() {
        #expect(StoreLanguageTable.mainCode(in: "BR") == "pt-BR")
        #expect(StoreLanguageTable.offers("pt-BR", in: "BR"))
        #expect(StoreLanguageTable.defaultCode(in: "US") == "en-US")
        #expect(StoreLanguageTable.offers("es-MX", in: "US"))
        #expect(!StoreLanguageTable.offers("de-DE", in: "US"))
    }

    // Europe

    @Test func germanyAndNorway() {
        #expect(StoreLanguageTable.mainCode(in: "DE") == "de-DE")
        // App Store Connect writes Norwegian "no".
        #expect(StoreLanguageTable.likelyLanguage(in: "NO") == "no")
        #expect(StoreLanguageTable.mainCode(in: "NO") == "no")
    }

    // Asia Pacific

    @Test func indiaShowsHindiAndThePhilippinesOnlyEnglish() {
        #expect(StoreLanguageTable.mainCode(in: "IN") == "hi")
        #expect(StoreLanguageTable.mainCode(in: "PH") == nil, "people speak Filipino, and Apple shows no page in it")
        #expect(StoreLanguageTable.defaultCode(in: "PH")?.hasPrefix("en") == true)
    }

    @Test func theTwoChinesesStayApart() {
        #expect(StoreLanguageTable.mainCode(in: "TW") == "zh-Hant")
        #expect(StoreLanguageTable.mainCode(in: "CN") == "zh-Hans")
        #expect(StoreLanguageTable.language(of: "zh-Hans") != StoreLanguageTable.language(of: "zh-Hant"))
    }

    // Africa, Middle East

    @Test func saudiArabiaAndIsrael() {
        #expect(StoreLanguageTable.mainCode(in: "SA") == "ar-SA")
        #expect(StoreLanguageTable.mainCode(in: "IL") == "he")
    }

    @Test func aCountryAppleDoesntListHasNoLanguages() {
        #expect(StoreLanguageTable.codes(in: "ZZ").isEmpty)
        #expect(!StoreLanguageTable.offers("en-US", in: "ZZ"))
    }
}
