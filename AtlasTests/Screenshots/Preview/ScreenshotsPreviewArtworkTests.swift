//
//  ScreenshotsPreviewArtworkTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// What Preview's App Store page draws of the header and search artwork
/// (board 93A): Now only what's live, Suggested what will be after the next
/// push, marked Not pushed.
@Suite("Screenshots Preview artwork, Now and Suggested")
struct ScreenshotsPreviewArtworkTests {
    private typealias Fixtures = StoreArtworkFixtures

    /// The page's artwork in German, as Now (`onTheStoreNow`) or Suggested
    /// draws it.
    private func artwork(_ live: LiveStoreArtworkSet, _ extras: ScreenshotExtras?, suggested: Bool) -> AppStorePreviewArtwork {
        AppStorePreviewArtwork(locale: "de-DE", live: live, extras: suggested ? extras : extras?.onTheStoreNow, searchShots: [])
    }

    @Test func withoutAHeaderThePageStartsWithTheIcon() {
        let live = Fixtures.liveSet()
        #expect(artwork(live, nil, suggested: false).headerContent == nil)
        #expect(artwork(live, Fixtures.extras(), suggested: true).headerContent == nil)
    }

    @Test func aLiveHeaderShowsInBoth() {
        let live = Fixtures.liveSet(header: ["de-DE"])
        let image = Fixtures.live(.header, "de-DE")
        #expect(artwork(live, nil, suggested: false).headerContent == .live(image))
        #expect(artwork(live, Fixtures.extras(), suggested: true).headerContent == .live(image))
    }

    @Test func aNewHeaderShowsOnlyWithTheSuggestions() {
        let file = Fixtures.handFile(.header)
        let extras = Fixtures.extras([file])
        let live = Fixtures.liveSet()
        #expect(artwork(live, extras, suggested: false).headerContent == nil, "Not on the App Store yet")
        let suggested = artwork(live, extras, suggested: true)
        #expect(suggested.headerContent == .file(file))
        #expect(suggested.header.state.isNotPushed, "Marked Not pushed")
    }

    @Test func aReplacedHeaderShowsWhatsLiveNow() {
        let file = Fixtures.handFile(.header)
        let extras = Fixtures.extras([file])
        let live = Fixtures.liveSet(header: ["de-DE"])
        let now = artwork(live, extras, suggested: false)
        #expect(now.headerContent == .live(Fixtures.live(.header, "de-DE")))
        #expect(now.header.state == .live)
        #expect(artwork(live, extras, suggested: true).headerContent == .file(file))
    }

    @Test func aHeaderMarkedToBeDeletedStaysUntilThePush() {
        var extras = Fixtures.extras()
        extras.markRemoval(.header, locale: "de-DE", at: Fixtures.date)
        let live = Fixtures.liveSet(header: ["de-DE"])
        #expect(artwork(live, extras, suggested: false).headerContent == .live(Fixtures.live(.header, "de-DE")))
        #expect(artwork(live, extras, suggested: true).headerContent == nil, "Gone after the push")
    }

    @Test func autopilotsWaitingSearchArtworkShowsOnlyWithTheSuggestions() {
        let file = Fixtures.madeFile(.search)
        var extras = ScreenshotExtras.byHand(at: Fixtures.date)
        extras.artwork = [file]
        let live = Fixtures.liveSet()
        let now = artwork(live, extras, suggested: false)
        #expect(now.searchContent == nil)
        #expect(now.searchNote == "No search artwork, so search shows screenshots 1–3.")
        #expect(artwork(live, extras, suggested: true).searchContent == .file(file))
    }

    @Test func aPushedFileStaysInNowSoItsLoopPlaysFromThisMac() {
        let file = Fixtures.handFile(.header)
        var extras = Fixtures.extras([file])
        extras.notePushed(file.id, fileID: file.fileID)
        let now = extras.onTheStoreNow
        #expect(now.pushedArtwork(.header, locale: "de-DE") == file)
        #expect(now.pendingArtwork(.header, locale: "de-DE") == nil)
    }

    @Test func nowLeavesTheExtrasThemselvesAlone() {
        let file = Fixtures.handFile(.header)
        var extras = Fixtures.extras([file])
        extras.markRemoval(.search, locale: "de-DE", at: Fixtures.date)
        _ = extras.onTheStoreNow
        #expect(extras.pendingArtwork(.header, locale: "de-DE") == file)
        #expect(extras.removal(.search, locale: "de-DE") != nil)
    }
}
#endif
