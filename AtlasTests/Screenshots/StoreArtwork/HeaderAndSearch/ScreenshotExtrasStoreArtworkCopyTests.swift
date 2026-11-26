//
//  ScreenshotExtrasStoreArtworkCopyTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Each language gets its own copy of the file, waiting in Review & Push
/// as New · not pushed or Replaced · not pushed, and undone on its own.
@Suite("Header and Search: each language's copy")
struct ScreenshotExtrasStoreArtworkCopyTests {
    private typealias Fixtures = StoreArtworkFixtures

    @Test func eachLanguageGetsItsOwnHandFileWithTheSameChecksum() throws {
        let source = Fixtures.handFile(.header, "en-US", fileID: "en-header")
        var extras = Fixtures.extras([source])
        extras.copyStoreArtwork([source], to: "fr-FR", at: Fixtures.date)
        extras.copyStoreArtwork([source], to: "de-DE", at: Fixtures.date)
        let french = try #require(extras.pendingArtwork(.header, locale: "fr-FR"))
        #expect(french.fileID == "en-header")
        #expect(french.id == "header-fr-FR")
        #expect(french.byHand != nil, "Undo Change removes it instead of discarding it")
        #expect(extras.pendingArtwork(.header, locale: "de-DE")?.fileID == "en-header")
        #expect(extras.pendingArtwork(.header, locale: "en-US") == source, "The source keeps its own")
    }

    @Test func anAutopilotFileIsCopiedWithItsHeadlineAndLoop() {
        var made = Fixtures.madeFile(.search, "en-US", fileID: "made")
        made.loop = ExtrasArtworkLoop(fileID: "loop", byteCount: 10, seconds: 20, framesPerSecond: 30, codec: "HEVC", isSeamless: true)
        let copy = ScreenshotExtras.copy(of: made, to: "it", at: Fixtures.date)
        #expect(copy.locale == "it")
        #expect(copy.headline == made.headline)
        #expect(copy.loop == made.loop)
        #expect(copy.byHand?.pixelSize == made.pixelSize)
    }

    @Test func theCopyIsNewWhereNothingIsLiveAndReplacedWhereSomethingIs() {
        let source = Fixtures.handFile(.header, "en-US", fileID: "en-header")
        var extras = Fixtures.extras([source])
        extras.copyStoreArtwork([source], to: "de-DE", at: Fixtures.date)
        extras.copyStoreArtwork([source], to: "fr-FR", at: Fixtures.date)
        let german = StoreArtworkSlot(place: .header, locale: "de-DE", live: Fixtures.live(.header, "de-DE"), extras: extras)
        let french = StoreArtworkSlot(place: .header, locale: "fr-FR", live: nil, extras: extras)
        #expect(german.state == .replaced)
        #expect(french.state == .new)
    }

    @Test func aCopyTakesBackADeletionThereAndUndoesAlone() {
        let source = Fixtures.handFile(.search, "en-US", fileID: "en-search")
        var extras = Fixtures.extras([source])
        extras.markRemoval(.search, locale: "ja", at: Fixtures.date)
        extras.copyStoreArtwork([source], to: "ja", at: Fixtures.date)
        extras.copyStoreArtwork([source], to: "it", at: Fixtures.date)
        #expect(extras.removal(.search, locale: "ja") == nil)
        extras.undoArtworkChange(.search, locale: "ja")
        #expect(extras.pendingArtwork(.search, locale: "ja") == nil)
        #expect(extras.pendingArtwork(.search, locale: "it")?.fileID == "en-search", "Italian keeps its copy")
    }

    @Test func theOneWideImageIsCopiedOnce() {
        let wide = ExtrasArtworkFile(kind: .wide, locale: "en-US", fileID: "wide", headline: "", fits: true, byteCount: 1, checks: [])
        var extras = Fixtures.extras()
        extras.artwork = [wide]
        extras.copyStoreArtwork([wide, wide], to: "fr-FR", at: Fixtures.date)
        #expect(extras.artwork.count { $0.locale == "fr-FR" } == 1)
        #expect(extras.pendingArtwork(.header, locale: "fr-FR")?.kind == .wide)
        #expect(extras.pendingArtwork(.search, locale: "fr-FR")?.kind == .wide)
    }
}
#endif
