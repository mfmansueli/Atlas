//
//  AppScreenshotFamilyTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@MainActor
@Suite("What an app's screenshots are for")
struct AppScreenshotFamilyTests {
    private func context(platform: String, watchOnly: Bool = false) -> ScreenshotsContext {
        var content = SampleStorePageContent.lumen(versionID: nil)
        content.version.platform = platform
        content.versions = [content.version]
        var context = ScreenshotsContext(content: content)
        context.isWatchOnly = watchOnly
        return context
    }

    @Test(arguments: [
        ("IOS", false, AppScreenshotFamily.iOS, ScreenshotDisplayType.iPhone),
        ("IOS", true, .watch, .watch),
        ("MAC_OS", false, .mac, .mac),
        ("VISION_OS", false, .vision, .visionPro),
    ])
    func theVersionOpenSaysTheFamily(platform: String, watchOnly: Bool, family: AppScreenshotFamily, main: ScreenshotDisplayType) {
        let context = context(platform: platform, watchOnly: watchOnly)
        #expect(context.family == family)
        #expect(context.family.mainDisplay == main)
        #expect(context.mayTake(main))
        #expect(context.mayTake(.iPhone) == (family == .iOS))
    }

    @Test func anIOSAppTakesWhatItsOtherVersionsAdd() {
        var context = context(platform: "IOS")
        #expect(!context.mayTake(.mac) && !context.mayTake(.visionPro) && !context.mayTake(.watch))
        context.hasMacVersion = true
        context.hasWatchApp = true
        #expect(context.mayTake(.mac) && context.mayTake(.watch) && context.mayTake(.iPad))
        #expect(context.family == .iOS)
    }
}
