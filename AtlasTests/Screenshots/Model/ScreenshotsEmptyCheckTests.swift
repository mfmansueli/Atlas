//
//  ScreenshotsEmptyCheckTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// Board 74 · 4: Screenshots is empty only with nothing on the App Store,
/// no capture and nothing added by hand.
@Suite("ScreenshotsEmptyCheck")
struct ScreenshotsEmptyCheckTests {
    @Test func nothingAnywhereIsEmpty() {
        let document = ScreenshotsSampleDocuments.document(for: .noCaptures)
        #expect(ScreenshotsEmptyCheck.isEmpty(live: LiveScreenshots(), document: document))
    }

    @Test func beforeTheDocumentIsReadItIsntEmptyYet() {
        #expect(!ScreenshotsEmptyCheck.isEmpty(live: LiveScreenshots(), document: nil))
    }

    @Test func screenshotsOnTheAppStoreAreSomething() {
        let document = ScreenshotsSampleDocuments.document(for: .noCaptures)
        #expect(!ScreenshotsEmptyCheck.isEmpty(live: ScreenshotsSampleDocuments.live, document: document))
    }

    @Test func liveSetsWithoutAScreenshotStillCountAsEmpty() {
        let document = ScreenshotsSampleDocuments.document(for: .noCaptures)
        var live = ScreenshotsSampleDocuments.live
        live.screenshotSets = live.screenshotSets.map { set in
            var empty = set
            empty.screenshots = []
            return empty
        }
        live.previewSets = []
        #expect(ScreenshotsEmptyCheck.isEmpty(live: live, document: document))
    }

    @Test func capturesAreSomething() {
        let document = ScreenshotsSampleDocuments.document(for: .standard)
        #expect(!document.captures.isEmpty)
        #expect(!ScreenshotsEmptyCheck.isEmpty(live: LiveScreenshots(), document: document))
    }
}
#endif
