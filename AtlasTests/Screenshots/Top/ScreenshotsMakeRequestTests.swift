//
//  ScreenshotsMakeRequestTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Make Screenshots… and Make Artwork… on Screenshots' row (board 93A):
/// the Autopilot bar's own requests, with their names and tooltips.
@Suite("ScreenshotsMakeRequest")
struct ScreenshotsMakeRequestTests {
    @Test func eachKindSendsTheAutopilotBarsRequest() {
        #expect(ScreenshotsMakeRequest.action(for: .screenshots) == .makeScreenshots)
        #expect(ScreenshotsMakeRequest.action(for: .headerAndSearch) == .makeArtwork)
    }

    @Test func bothOpenTheScreenshotsSectionBehindPro() {
        for kind in ScreenshotsKind.allCases {
            let action = ScreenshotsMakeRequest.action(for: kind)
            #expect(action.section == .screenshots)
            #expect(action.paywall == .autopilot)
        }
    }

    @Test func titlesAndTooltips() {
        #expect(ScreenshotsMakeRequest.title(for: .screenshots) == "Make Screenshots…")
        #expect(ScreenshotsMakeRequest.title(for: .headerAndSearch) == "Make Artwork…")
        #expect(ScreenshotsMakeRequest.tooltip(for: .screenshots) == "Autopilot captures the app on each device and writes the captions, in every language")
        #expect(
            ScreenshotsMakeRequest.tooltip(for: .headerAndSearch)
                == "Autopilot makes a header and search results artwork with Claude Design, in this language"
        )
    }
}
