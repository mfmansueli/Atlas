//
//  MCPWatchSizesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `propose_screenshot_file` keeps Apple Watch screenshots one size in
/// every language, as the page does (board 94).
@MainActor
@Suite("MCP · Apple Watch's one size")
struct MCPWatchSizesTests {
    private let ultra = PixelSize(width: 422, height: 514)
    private let series10 = PixelSize(width: 416, height: 496)

    /// English is live at the Ultra size; German has a Series 10 file added
    /// by hand.
    private func fixtures() -> (ScreenshotsDocument, LiveScreenshots) {
        let live = LiveScreenshots(screenshotSets: [
            LiveScreenshotSet(id: "set-en", locale: "en-US", displayType: .watch, screenshots: [
                LiveScreenshot(id: "en-1", fileName: "1.png", pixelSize: ultra),
                LiveScreenshot(id: "en-2", fileName: "2.png", pixelSize: ultra),
            ]),
        ])
        var document = ScreenshotsDocument(captures: CaptureIndex(), scope: LocaleScope(primary: "en-US"))
        let german = ScreenshotHandSet(locale: "de-DE", displayType: .watch, slots: [
            ScreenshotHandSlot(base: nil, file: ScreenshotHandTestFiles.file("de-1", size: series10)),
        ])
        document.setHandSet(german, locale: "de-DE", displayType: .watch)
        return (document, live)
    }

    @Test func everyOtherLanguageCountsLiveOrByHand() {
        let (document, live) = fixtures()
        let inUse = MCPWatchSizes.inUse(document: document, live: live, locale: "fr-FR", replacing: nil)
        #expect(inUse.otherLanguages.sorted { $0.width < $1.width } == [series10, ultra, ultra])
        #expect(inUse.thisLanguage.isEmpty)
        #expect(WatchSizeRule.sizeInUse(inUse) == ultra)
    }

    @Test func theScreenshotBeingReplacedDoesntCount() {
        let (document, live) = fixtures()
        let inUse = MCPWatchSizes.inUse(document: document, live: live, locale: "en-US", replacing: 0)
        #expect(inUse.thisLanguage == [ultra])
        #expect(inUse.otherLanguages == [series10])
    }

    @Test func aFileOfAnotherSizeIsRefusedWithTheSizeToUse() {
        let upload = ScreenshotHandUploads.Upload(
            appID: "app", file: ScreenshotHandTestFiles.file("new", size: series10), hasTransparency: false
        )
        let problem = ProposeScreenshotFileTool.problem(upload, on: .watch, watch: WatchSizeRule.InUse(otherLanguages: [ultra]))
        #expect(problem?.contains("same size in every language") == true)
        #expect(problem?.hasSuffix("Send a 422 × 514 file.") == true)
        #expect(ProposeScreenshotFileTool.problem(upload, on: .watch) == nil, "The first size any language uses fits")
    }

    @Test func otherDevicesTakeAnyOfTheirSizes() {
        let upload = ScreenshotHandUploads.Upload(
            appID: "app", file: ScreenshotHandTestFiles.file("iphone", size: PixelSize(width: 1290, height: 2796)), hasTransparency: false
        )
        #expect(ProposeScreenshotFileTool.problem(upload, on: .iPhone, watch: WatchSizeRule.InUse(otherLanguages: [ultra])) == nil)
    }
}
#endif
