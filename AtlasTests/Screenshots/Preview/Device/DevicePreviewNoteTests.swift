//
//  DevicePreviewNoteTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Which line goes with the page Preview shows.
@Suite("Preview · the line with the page")
struct DevicePreviewNoteTests {
    private typealias Fixtures = DevicePreviewTestFixtures

    private func note(_ preview: DevicePreview, _ side: DevicePreviewSide = .after, on platform: DevicePagePlatform) -> String? {
        DevicePreviewNote(preview: preview, side: side, platform: platform, locale: .german, primary: .englishUS, isOnAppStore: true).text
    }

    private var waiting: DevicePreview { Fixtures.preview(Fixtures.shots("a", "b"), waiting: [.subtitle: "New"]) }

    @Test func theWatchCountsItsScreenshots() {
        #expect(note(Fixtures.preview(Fixtures.shots("a", "b")), on: .watch) == "2 screenshots, the same size in every language.")
        #expect(note(Fixtures.preview(Fixtures.shots("a")), on: .watch) == "1 screenshot, the same size in every language.")
        #expect(note(waiting, .now, on: .watch) == "2 screenshots, the same size in every language.")
    }

    @Test func aLandscapePageSaysNothingUntilSomethingWaits() {
        #expect(note(Fixtures.preview(Fixtures.shots("a")), on: .mac) == nil)
        #expect(note(waiting, on: .mac) == "The subtitle is new.")
        #expect(note(waiting, .now, on: .mac) == "What people see today.")
    }

    @Test func aPageWithoutScreenshotsSaysAppReviewNeedsOne() {
        let empty = Fixtures.preview(DevicePreview.Shots())
        #expect(note(empty, on: .mac) == "This app needs at least one \(ScreenshotDisplayType.mac.title) screenshot before you can submit it.")
        #expect(note(empty, on: .watch) == nil, "It's already beside the page")
        #expect(DevicePreviewNote.missing(on: .watch) == "This app needs at least one Apple Watch screenshot before you can submit it.")
    }

    @Test func anotherLanguagesScreenshotsAreNamed() {
        let borrowed = Fixtures.preview(DevicePreview.Shots(), primary: Fixtures.shots("a"))
        #expect(note(borrowed, on: .watch) == "German uses the English (U.S.) screenshots.")
    }
}
