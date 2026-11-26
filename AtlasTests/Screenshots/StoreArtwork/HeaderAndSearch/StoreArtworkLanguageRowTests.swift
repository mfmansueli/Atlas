//
//  StoreArtworkLanguageRowTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// "In every language": each language's header and search values, and
/// the open one.
@Suite("Header and Search: In every language")
struct StoreArtworkLanguageRowTests {
    @Test func headerValues() {
        #expect(StoreArtworkState.live.everyLanguageTitle(for: .header) == "Own header")
        #expect(StoreArtworkState.new.everyLanguageTitle(for: .header) == "New · not pushed")
        #expect(StoreArtworkState.replaced.everyLanguageTitle(for: .header) == "Replaced · not pushed")
        #expect(StoreArtworkState.willBeDeleted.everyLanguageTitle(for: .header) == "Will be deleted")
        #expect(StoreArtworkState.none.everyLanguageTitle(for: .header) == "None")
    }

    @Test func searchValues() {
        #expect(StoreArtworkState.live.everyLanguageTitle(for: .search) == "Own artwork")
        #expect(StoreArtworkState.none.everyLanguageTitle(for: .search) == "None · screenshots 1–3")
        #expect(StoreArtworkState.new.everyLanguageTitle(for: .search) == "New · not pushed")
    }

    @Test func rowsFollowTheLanguagesAndMarkTheOpenOne() {
        let rows = StoreArtworkLanguageRow.rows(locales: [.englishUS, .german, .french], open: .german) { place, code in
            switch code {
            case "en-US": .live
            case "de-DE": place == .header ? .replaced : .none
            default: .none
            }
        }
        #expect(rows.map(\.id) == ["en-US", "de-DE", "fr-FR"])
        #expect(rows.map(\.isOpen) == [false, true, false])
        #expect(rows[0].headerTitle == "Own header")
        #expect(rows[0].searchTitle == "Own artwork")
        #expect(rows[1].headerTitle == "Replaced · not pushed")
        #expect(rows[2].searchTitle == "None · screenshots 1–3")
        #expect(rows[1].accessibilityLabel == "German. Header: Replaced · not pushed. Search results: None · screenshots 1–3. Shown above")
    }

    @Test func allLanguagesMarksNone() {
        let rows = StoreArtworkLanguageRow.rows(locales: [.englishUS, .german], open: nil) { _, _ in .none }
        #expect(rows.allSatisfy { !$0.isOpen })
    }
}
#endif
