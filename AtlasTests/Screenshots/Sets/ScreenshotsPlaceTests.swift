//
//  ScreenshotsPlaceTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The one word for a screenshot with nothing left to push (README-DS §20):
/// where it is, never "Live" or "read-only".
@Suite("Where the screenshots are")
struct ScreenshotsPlaceTests {
    @Test func eachPlaceHasItsWords() {
        #expect(ScreenshotsPlace.onAppStore.title == "On the App Store")
        #expect(ScreenshotsPlace.inVersion("1.4").title == "In 1.4")
        #expect(ScreenshotsPlace.sent.title == "Sent")
    }

    /// The set in App Store Connect isn't always what people see, so the
    /// switch beside New doesn't say it is.
    @Test func theSwitchComparesCurrentAndNew() {
        #expect(StudioSetChoice.allCases.map(\.title) == ["Current", "New"])
        #expect(ReviewViewerSide.allCases.map(\.title) == ["Current", "New"])
    }
}
