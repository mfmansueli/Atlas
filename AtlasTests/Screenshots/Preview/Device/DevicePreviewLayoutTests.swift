//
//  DevicePreviewLayoutTests.swift
//  AtlasTests
//

import CoreGraphics
import Testing
@testable import Atlas

/// How big Preview's sheet is over its window.
@Suite("Preview · the sheet's size")
struct DevicePreviewLayoutTests {
    @Test func aWideWindowHasTheWholeSheet() {
        let window = CGSize(width: 1200, height: 860)
        #expect(DevicePreviewLayout(platform: .watch, window: window).width == 720)
        #expect(DevicePreviewLayout(platform: .mac, window: window).width == 820)
        #expect(DevicePreviewLayout(platform: .vision, window: window).width == 820)
        #expect(!DevicePreviewLayout(platform: .mac, window: window).isSmall)
    }

    @Test(arguments: [CGSize(width: 860, height: 800), CGSize(width: 1200, height: 560)])
    func aNarrowOrShortOneHasTheSmallSheet(window: CGSize) {
        let layout = DevicePreviewLayout(platform: .mac, window: window)
        #expect(layout.isSmall)
        #expect(layout.width == 584)
    }

    @Test func itNeverGetsTallerThanItsWindow() {
        let layout = DevicePreviewLayout(platform: .mac, window: CGSize(width: 1200, height: 800))
        #expect(layout.bodyMaxHeight + Metrics.devicePreviewFrameHeight < 800 + Metrics.windowToolbarHeight)
        #expect(DevicePreviewLayout(platform: .watch, window: nil).isSmall, "The smallest window until it's known")
    }
}
