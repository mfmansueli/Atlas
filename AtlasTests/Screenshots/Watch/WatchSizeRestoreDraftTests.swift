//
//  WatchSizeRestoreDraftTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// What Restore previous screenshots promises after an Apple Watch size
/// change (README-DS §33): what comes back and what comes off in every
/// language, and the changes it drops.
@MainActor
@Suite("Apple Watch size change · restore sheet")
struct WatchSizeRestoreDraftTests {
    private typealias Fixtures = WatchSizeLanguagesFixtures

    @Test func everyLanguageGoesBackTogether() throws {
        let draft = Fixtures.draft()
        #expect(draft.isWatchTogether)
        #expect(draft.displays == [.watch])
        #expect(draft.pages.map(\.locale.code) == Fixtures.locales)
        for page in draft.pages {
            let locale = page.locale.code
            #expect(page.comesBack.map(\.liveID) == ["old-\(locale)-0", "old-\(locale)-1"])
            // What Atlas put in the other size comes off with it.
            #expect(page.comesOff.map(\.id) == ["new-\(locale)-a", "new-\(locale)-b"])
        }
        let requests = try draft.requests(from: #require(draft.pages.last))
        #expect(requests.map(\.locale) == Fixtures.locales)
        #expect(draft.count(of: requests) == 6)
        #expect(draft.lost(to: requests).isEmpty)
    }

    /// Atlas doesn't make these screenshots, so no language stops following
    /// the template for them.
    @Test func theyArentPinned() {
        let draft = Fixtures.draft()
        #expect(draft.requests.allSatisfy { $0.onlyOn == .watch && $0.pinsLocale == false })
        #expect(draft.templateLocales.isEmpty)
    }

    /// The size didn't change: each language goes back on its own.
    @Test func atTheSameSizeEachGoesBackOnItsOwn() throws {
        var live = Fixtures.oldLive
        for index in live.screenshotSets.indices {
            live.screenshotSets[index].screenshots = live.screenshotSets[index].screenshots.map { shot in
                var shot = shot
                shot.id = "newer-\(shot.id)"
                shot.checksum = shot.checksum.map { "newer-\($0)" }
                return shot
            }
        }
        let draft = Fixtures.draft(Fixtures.changed(in: []), live: live)
        #expect(!draft.isWatchTogether)
        let german = try #require(draft.pages.first { $0.locale.code == "de-DE" })
        #expect(draft.requests(from: german).map(\.locale) == ["de-DE"])
        #expect(draft.count(of: draft.requests(from: german)) == 2)
    }

    /// Japanese had no screenshots of its own before that push: the ones it
    /// got at the new size come off too.
    @Test func aLanguageThatHadNoneLosesTheNewOnes() throws {
        let draft = Fixtures.draft(backup: Fixtures.backup(of: ["en-US", "de-DE"]))
        let japanese = try #require(draft.pages.last)
        #expect(japanese.locale.code == "ja")
        #expect(!japanese.hasKept)
        #expect(japanese.comesBack.isEmpty)
        #expect(japanese.comesOff.count == 2)
        #expect(draft.count(of: draft.requests) == 4)
        #expect(ScreenshotRestoreText.note(japanese, primaryLocaleName: draft.primaryLocaleName) == "Had none · used English (U.S.)")
    }

    /// The design's: a new order is one change, a replaced screenshot two
    /// (its file, and what it takes off).
    @Test func changesNotPushedAreNamed() throws {
        var document = Fixtures.pushed
        var english = try #require(document.handSet(locale: "en-US", displayType: .watch))
        english.swap(english.slots[0].id, english.slots[1].id)
        document.setHandSet(english, locale: "en-US", displayType: .watch)
        var german = try #require(document.handSet(locale: "de-DE", displayType: .watch))
        german.replace(position: 1, with: ScreenshotHandTestFiles.file("another", size: Fixtures.newSize))
        document.setHandSet(german, locale: "de-DE", displayType: .watch)

        let draft = Fixtures.draft(document)
        let lost = draft.lost(to: draft.requests)
        #expect(ScreenshotRestoreText.lostTitle(lost.count) == "3 changes you haven’t pushed will be lost")
        let detail = ScreenshotRestoreText.lostDetail(lost) { StoreLocaleCatalog.locale(code: $0)?.name ?? $0 }
        #expect(detail == "The new order in English (U.S.) and a replaced screenshot in German. Restoring puts the whole set back.")
        #expect(ScreenshotRestoreText.button(count: 6, losesChanges: !lost.isEmpty) == "Restore Anyway")
    }

    @Test func whatIsntKnownIsntPromised() {
        let draft = ScreenshotRestoreDraft.keptOnly(Fixtures.backup(), codes: Fixtures.locales, primaryLocaleName: "English (U.S.)", problem: "Offline")
        #expect(draft.requests.isEmpty, "Restore stays off")
        #expect(draft.pages.count == 3)
        #expect(draft.pages.allSatisfy { $0.comesBack.count == 2 && $0.comesOff.isEmpty })
        #expect(draft.liveProblem == "Offline")
    }
}
#endif
