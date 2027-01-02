//
//  WatchSizeRestoreTextTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The words of Restore previous screenshots, as README-DS §33 has them.
@MainActor
@Suite("Restore previous screenshots · words")
struct WatchSizeRestoreTextTests {
    private typealias Fixtures = WatchSizeLanguagesFixtures
    private typealias Text = ScreenshotRestoreText

    @Test func theSubtitleSaysWhyEveryLanguageGoes() {
        let moment = WatchSizeText.moment(Fixtures.pushDate)
        #expect(Text.subtitle(date: Fixtures.pushDate, together: nil) == "From before the push of \(moment).")
        #expect(Text.subtitle(date: Fixtures.pushDate, together: 3)
            == "From before the push of \(moment). Apple Watch has one size, so all 3 languages go back together.")
    }

    @Test func theButtonCountsEveryLanguage() {
        #expect(Text.button(count: 15, losesChanges: false) == "Restore 15 Screenshots")
        #expect(Text.button(count: 1, losesChanges: false) == "Restore 1 Screenshot")
    }

    @Test func theCardsSayTheSizeAndItsWatches() throws {
        let page = try #require(Fixtures.draft().pages.first)
        #expect(Text.comesBack(page.comesBack) == "2 at 396 × 484 px · Series 7, 8 and 9")
        #expect(Text.comesOff(page.comesOff) == "2 at 422 × 514 px, added by that push")
        #expect(Text.comesBackSpoken(page.comesBack) == "Comes back: 2 screenshots at 396 by 484 pixels")
        #expect(Text.comesOffSpoken(page.comesOff) == "Comes off: 2 screenshots at 422 by 514 pixels")
    }

    @Test func theToastSaysWhatWasDropped() {
        #expect(Text.queued(15, dropped: 0) == "15 old screenshots are in Review & Push. Nothing was pushed.")
        #expect(Text.queued(15, dropped: 3) == "15 old screenshots are in Review & Push. 3 changes were dropped.")
        #expect(Text.queued(1, dropped: 1) == "1 old screenshot is in Review & Push. 1 change was dropped.")
    }
}
#endif
