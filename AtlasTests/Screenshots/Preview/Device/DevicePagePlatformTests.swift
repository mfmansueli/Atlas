//
//  DevicePagePlatformTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Which page Preview draws (README-DS §31).
@Suite("Preview · the app's own device")
struct DevicePagePlatformTests {
    @Test(arguments: ScreenshotDisplayType.allCases)
    func anAppWithAnIPhoneVersionKeepsTheIPhonePage(display: ScreenshotDisplayType) {
        #expect(DevicePagePlatform(family: .iOS, display: display) == nil)
    }

    @Test func theOthersShowTheirOwn() {
        #expect(DevicePagePlatform(family: .watch, display: .watch) == .watch)
        #expect(DevicePagePlatform(family: .mac, display: .mac) == .mac)
        #expect(DevicePagePlatform(family: .vision, display: .visionPro) == .vision)
    }

    /// The device in view may not have followed the app yet.
    @Test func neverTheIPhonePage() {
        #expect(DevicePagePlatform(family: .watch, display: .iPhone) == .watch)
        #expect(DevicePagePlatform(family: .mac, display: .iPhone) == .mac)
        #expect(DevicePagePlatform(family: .vision, display: .iPad) == .vision)
    }

    @Test func theSubtitleNamesTheDevice() {
        #expect(DevicePagePlatform.watch.subtitle(localeName: "English (U.S.)") == "English (U.S.) · the page people open on Apple Watch")
        #expect(DevicePagePlatform.mac.subtitle(localeName: "English (U.S.)") == "English (U.S.) · the page people open on a Mac")
        #expect(DevicePagePlatform.vision.subtitle(localeName: "German") == "German · the page people open on Apple Vision Pro")
    }

    @Test func screenshotsAreSmallerInASmallWindow() {
        #expect(DevicePagePlatform.mac.shotSize(isSmall: false) == Metrics.macPageShot)
        #expect(DevicePagePlatform.mac.shotSize(isSmall: true) == Metrics.macPageShotSmall)
        #expect(DevicePagePlatform.vision.shotSize(isSmall: true) == Metrics.visionPageShotSmall)
        #expect(DevicePagePlatform.watch.shotSize(isSmall: true) == DevicePagePlatform.watch.shotSize(isSmall: false), "The size of the wrist")
        #expect(DevicePagePlatform.vision.hasRoundIcon)
        #expect(!DevicePagePlatform.mac.hasRoundIcon)
    }
}
