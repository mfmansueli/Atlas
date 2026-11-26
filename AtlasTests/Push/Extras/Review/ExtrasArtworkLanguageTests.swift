//
//  ExtrasArtworkLanguageTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Review & Push lists header and search changes one row per language
/// (board 94): "Screenshots · German · Header and search: Header added,
/// Search results artwork replaced".
@MainActor
@Suite("Extras review: a row per language")
struct ExtrasArtworkLanguageTests {
    private typealias Fixtures = ExtrasReviewFixtures

    @Test func eachLanguageSaysWhatChangesOnItsPage() throws {
        var live = LiveStoreArtworkSet()
        live.byLocale["de-DE"] = LiveStoreArtwork(header: nil, search: StoreArtworkFixtures.live(.search, "de-DE"))
        let plan = try #require(Fixtures.planner.plan(
            appID: "app-1", appName: "Lumen Journal", extras: Fixtures.extras(previews: false), context: Fixtures.context(), live: live
        ))
        let languages = plan.artworkLanguages
        #expect(languages.map(\.id) == ["en-US", "fr-FR", "de-DE"], "Primary first, then by name")
        let german = try #require(languages.first { $0.id == "de-DE" })
        #expect(german.title == "Screenshots · German · Header and search: Header added, Search results artwork replaced")
        #expect(languages.first?.title == "Screenshots · English (U.S.) · Header and search: Header added, Search results artwork added")
    }

    @Test func withoutWhatsLiveAFileAtlasPushedBeforeCountsAsLive() throws {
        var extras = Fixtures.extras(previews: false)
        extras.pushedChecksums = ["header-fr-FR": "an-older-file"]
        let plan = try #require(Fixtures.plan(extras))
        let french = try #require(plan.artworkLanguages.first { $0.id == "fr-FR" })
        #expect(french.changesTitle == "Header replaced, Search results artwork added")
    }

    @Test func aDeletionAndAFileShareTheirLanguagesRow() throws {
        var extras = ScreenshotExtras.byHand(at: StoreArtworkFixtures.date)
        extras.setHandArtwork(StoreArtworkFixtures.handFile(.search, "ja"))
        extras.markRemoval(.header, locale: "ja", at: StoreArtworkFixtures.date)
        let plan = try #require(Fixtures.plan(extras))
        let japanese = try #require(plan.artworkLanguages.first)
        #expect(plan.artworkLanguages.count == 1)
        #expect(japanese.items.count == 2)
        #expect(japanese.title == "Screenshots · Japanese · Header and search: Header deleted, Search results artwork added")
    }

    @Test func theWideImageNamesBothPlaces() throws {
        let plan = try #require(Fixtures.plan(Fixtures.extras(size: .wide, previews: false)))
        let english = try #require(plan.artworkLanguages.first)
        #expect(english.changesTitle == "Header added, Search results artwork added")
    }

    @Test func appPreviewsStayOutOfTheRows() throws {
        let plan = try #require(Fixtures.plan())
        let onlyArtwork = plan.artworkLanguages.flatMap(\.items).allSatisfy(\.isStoreArtwork)
        #expect(onlyArtwork)
        #expect(plan.items.contains { !$0.isStoreArtwork }, "The App Preview is still in the plan")
        #expect(plan.showsArtworkCard)
    }
}
#endif
