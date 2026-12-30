//
//  TranslationMarketNotesTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Each language's agent learns its market's own variant, and what the
/// keywords' 100 characters count in its script.
@Suite("TranslationMarketNotes")
struct TranslationMarketNotesTests {
    @Test(arguments: StoreLocaleCatalog.all)
    func everyLocaleHasANote(_ locale: StoreLocale) {
        #expect(!TranslationMarketNotes.note(for: locale).isEmpty)
        #expect(TranslationMarketNotes.keywordRules(for: locale).contains("100 characters"))
    }

    @Test func portugueseVariantsDontMixVocabulary() {
        let brazil = TranslationMarketNotes.note(for: .portugueseBrazil)
        let portugal = TranslationMarketNotes.note(for: .portuguesePortugal)
        #expect(brazil.contains("celular") && brazil.contains("você"))
        #expect(portugal.contains("telemóvel") && portugal.contains("ecrã"))
        #expect(portugal.contains("Never Brazilian forms"))
        #expect(brazil.contains("Never European forms"))
    }

    @Test func spanishVariantsDiffer() {
        #expect(TranslationMarketNotes.note(for: .spanishMexico).contains("never vosotros"))
        #expect(TranslationMarketNotes.note(for: .spanishSpain).contains("vosotros"))
        #expect(TranslationMarketNotes.note(for: .spanishMexico).contains("celular"))
        #expect(TranslationMarketNotes.note(for: .spanishSpain).contains("móvil"))
    }

    @Test func chineseScriptsAreWrittenNotConverted() {
        #expect(TranslationMarketNotes.note(for: .chineseSimplified).contains("mainland"))
        let traditional = TranslationMarketNotes.note(for: .chineseTraditional)
        #expect(traditional.contains("Taiwan"))
        #expect(traditional.contains("don't convert Simplified Chinese"))
    }

    @Test func keywordRulesSayWhenSignsCountApart() {
        #expect(TranslationMarketNotes.keywordRules(for: .thai).contains("one more character"))
        #expect(!TranslationMarketNotes.keywordRules(for: .japanese).contains("one more character"))
        #expect(TranslationMarketNotes.keywordRules(for: .german).contains("no space after a comma"))
    }
}
