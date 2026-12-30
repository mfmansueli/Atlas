//
//  StoreLocaleCatalogTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

@Suite("StoreLocaleCatalog")
struct StoreLocaleCatalogTests {
    private let all = StoreLocaleCatalog.all

    @Test func hasThe50AppStoreLocalesOnce() {
        #expect(all.count == 50)
        #expect(Set(all.map(\.code)).count == 50)
        #expect(Set(all.map(\.name)).count == 50)
        #expect(all.map(\.name) == all.map(\.name).sorted())
    }

    /// Every language of Apple's table by country is one Atlas can write.
    @Test func everyLanguageOfTheCountriesTableIsInTheCatalog() {
        for territory in ["IN", "PK", "SI", "US", "CH"] {
            let codes = StoreLanguageTable.codes(in: territory)
            #expect(!codes.isEmpty)
            for code in codes { #expect(StoreLocaleCatalog.locale(code: code) != nil, "\(territory) \(code)") }
        }
    }

    @Test(arguments: [
        ("bn-BD", "Bangla", "bn"), ("gu-IN", "Gujarati", "gu"), ("kn-IN", "Kannada", "kn"), ("ml-IN", "Malayalam", "ml"), ("mr-IN", "Marathi", "mr"),
        ("or-IN", "Odia", "or"), ("pa-IN", "Punjabi", "pa"), ("sl-SI", "Slovenian", "sl"), ("ta-IN", "Tamil", "ta"), ("te-IN", "Telugu", "te"),
        ("ur-PK", "Urdu", "ur"),
    ])
    func theLaterLanguagesHaveEverythingTheOthersHave(code: String, name: String, language: String) throws {
        let locale = try #require(StoreLocaleCatalog.locale(code: code))
        #expect(locale.name == name)
        #expect(locale.languageIdentifier == language)
        #expect(StoreLocaleCatalog.resolve(language) == .inferred(locale))
        #expect(StoreGetTitle.title(for: code) != "Get")
        let words = AppStoreWords.words(for: code)
        #expect(words.happeningNow != "Happening now")
        #expect(words.upcoming != "Upcoming")
        #expect(words.versionText("1.4").contains("1.4"))
        #expect(!TranslationMarketNotes.note(for: locale).hasPrefix("Write \(name) the way"))
    }

    @Test func keepsAppStoreConnectsOrderAndCodes() {
        #expect(all.first?.code == "ar-SA")
        #expect(all.last?.code == "vi")
        #expect(all.map(\.code).contains("zh-Hans"))
        #expect(all.map(\.code).contains("no"))
        #expect(StoreLocale.englishUS.name == "English (U.S.)")
        #expect(StoreLocale.portugueseBrazil.name == "Portuguese (Brazil)")
    }

    @Test func onlyArabicHebrewAndUrduAreRightToLeft() {
        #expect(all.filter(\.isRTL).map(\.code) == ["ar-SA", "he", "ur-PK"])
        #expect(all.filter { ScreenshotScript(locale: $0).isRightToLeft } == all.filter(\.isRTL))
    }

    @Test func flagsUseRegionalIndicators() {
        #expect(StoreLocale.german.flag == "🇩🇪")
        #expect(StoreLocale.japanese.flag == "🇯🇵")
        #expect(StoreLocale.arabic.flag == "🇸🇦")
        #expect(StoreLocale.catalan.flag == "🇦🇩")
        #expect(StoreLocale.englishUK.flag == "🇬🇧")
    }

    @Test func translationLanguages() {
        #expect(StoreLocale.german.languageIdentifier == "de")
        #expect(StoreLocale.norwegian.languageIdentifier == "nb")
        #expect(StoreLocale.portugueseBrazil.language.languageCode?.identifier == "pt")
        #expect(StoreLocale.englishUS.isSameLanguage(as: .englishUK))
        #expect(StoreLocale.portuguesePortugal.isSameLanguage(as: .portugueseBrazil))
        #expect(!StoreLocale.chineseSimplified.isSameLanguage(as: .chineseTraditional))
        #expect(!StoreLocale.german.isSameLanguage(as: .french))
    }

    @Test func exactLookupIgnoresCaseAndUnderscores() {
        #expect(StoreLocaleCatalog.locale(code: "de-DE") == .german)
        #expect(StoreLocaleCatalog.locale(code: "DE_de") == .german)
        #expect(StoreLocaleCatalog.locale(code: " zh-hans ") == .chineseSimplified)
        #expect(StoreLocaleCatalog.locale(code: "de") == nil)
    }

    @Test func resolvingIsTolerantOfOtherTools() {
        #expect(StoreLocaleCatalog.resolve("en-us") == .exact(.englishUS))
        #expect(StoreLocaleCatalog.resolve("de") == .inferred(.german))
        #expect(StoreLocaleCatalog.resolve("it-IT") == .inferred(.italian))
        #expect(StoreLocaleCatalog.resolve("ja_JP") == .inferred(.japanese))
        #expect(StoreLocaleCatalog.resolve("nb") == .exact(.norwegian))
        #expect(StoreLocaleCatalog.resolve("zh-TW") == .exact(.chineseTraditional))
        #expect(StoreLocaleCatalog.resolve("es-419") == .exact(.spanishMexico))
        #expect(StoreLocaleCatalog.resolve("pt") == .ambiguous([.portugueseBrazil, .portuguesePortugal]))
        #expect(StoreLocaleCatalog.resolve("zh").locale == nil)
        #expect(StoreLocaleCatalog.resolve("xx") == .unknown)
        #expect(StoreLocaleCatalog.resolve("") == .unknown)
    }

    @Test func siblingPairs() {
        let pairs = StoreLocaleCatalog.siblingPairs.map(\.id)
        #expect(pairs == [
            "en-US→en-GB", "en-US→en-AU", "en-US→en-CA", "es-ES→es-MX", "pt-BR→pt-PT", "pt-PT→pt-BR", "fr-FR→fr-CA",
        ])
        #expect(StoreLocaleCatalog.siblingPairs.first?.title == "English (U.S.) → English (U.K.)")
        #expect(StoreLocaleCatalog.siblingPairs(into: .portugueseBrazil).map(\.source) == [.portuguesePortugal])
        #expect(StoreLocaleCatalog.siblingPairs(into: .german).isEmpty)
    }
}
