//
//  StoreArtworkCopyDraftTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// "Use the English (U.S.) Artwork in Other Languages" (board 94): which
/// places and languages come checked, and the sheet's words.
@Suite("Header and Search: the copy sheet")
struct StoreArtworkCopyDraftTests {
    private let locales: [StoreLocale] = [.englishUS, .german, .french, .japanese, .italian]

    /// English and Japanese have both; German only a header.
    private func shows(_ place: StoreArtworkPlace, _ code: String) -> Bool {
        switch code {
        case "en-US", "ja": true
        case "de-DE": place == .header
        default: false
        }
    }

    @Test func theSourceIsLeftOutAndThoseMissingArtworkComeChecked() {
        let draft = StoreArtworkCopyDraft.make(source: .englishUS, locales: locales, shows: shows)
        #expect(draft.languages.map(\.id) == ["de-DE", "fr-FR", "ja", "it"])
        #expect(draft.checkedLocales.map(\.code) == ["de-DE", "fr-FR", "it"], "Japanese has both")
        #expect(draft.available == [.header, .search])
        #expect(draft.copiedPlaces == [.header, .search])
    }

    @Test func onlyThePlacesTheSourceHasAreOffered() {
        let draft = StoreArtworkCopyDraft.make(source: .german, locales: locales, shows: shows)
        #expect(draft.available == [.header])
        #expect(draft.checkedLocales.map(\.code) == ["fr-FR", "it"], "Only languages without a header miss what German has")
        var toggled = draft
        toggled.toggle(.search)
        #expect(toggled.places == [.header], "A place the source hasn't can't be checked")
    }

    @Test func copyFromChecksOnlyTheOpenLanguage() {
        let draft = StoreArtworkCopyDraft.make(source: .englishUS, locales: locales, shows: shows, checking: "fr-FR")
        #expect(draft.checkedLocales.map(\.code) == ["fr-FR"])
        #expect(draft.summary == "1 language selected")
        #expect(draft.copyTitle == "Copy to 1 Language")
    }

    @Test func titlesCountTheCheckedLanguages() {
        var draft = StoreArtworkCopyDraft.make(source: .englishUS, locales: locales, shows: shows)
        #expect(draft.title == "Use the English (U.S.) Artwork in Other Languages")
        #expect(draft.summary == "3 languages selected")
        #expect(draft.copyTitle == "Copy to 3 Languages")
        #expect(draft.canCopy)
        for code in ["de-DE", "fr-FR", "it"] {
            draft.toggle(language: code)
        }
        #expect(draft.summary == "0 languages selected")
        #expect(!draft.canCopy, "Nothing checked")
        draft.toggle(language: "ja")
        draft.toggle(.header)
        draft.toggle(.search)
        #expect(!draft.canCopy, "No place checked")
    }

    @Test func eachLanguageSaysWhatItHasNow() {
        let draft = StoreArtworkCopyDraft.make(source: .french, locales: locales + [.arabic]) { place, code in
            switch code {
            case "en-US": true
            case "de-DE": place == .header
            case "ja": place == .search
            default: code == "fr-FR"
            }
        }
        let now = Dictionary(uniqueKeysWithValues: draft.languages.map { ($0.id, $0.nowTitle) })
        #expect(now["en-US"] == "Has both")
        #expect(now["de-DE"] == "No search artwork")
        #expect(now["ja"] == "No header")
        #expect(now["it"] == "Has neither")
        #expect(draft.languages.first { $0.id == "it" }?.accessibilityLabel == "Italian, Has neither")
    }
}
#endif
