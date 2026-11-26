//
//  ScreenshotHandDeviceSplitTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// iPhone Duo's outer and inner displays share one App Store Connect set:
/// its screenshots are shown and counted per display by their size.
@Suite("ScreenshotHandDeviceSplit")
struct ScreenshotHandDeviceSplitTests {
    private let outer = PixelSize(width: 1398, height: 2034)
    private let inner = PixelSize(width: 2007, height: 2853)

    @Test func duoScreenshotsGoToTheDisplayTheirSizeIsFor() {
        #expect(ScreenshotHandDeviceSplit.device(for: outer, on: .iPhoneDuo) == .iPhoneDuoOuter)
        #expect(ScreenshotHandDeviceSplit.device(for: outer.rotated, on: .iPhoneDuo) == .iPhoneDuoOuter)
        #expect(ScreenshotHandDeviceSplit.device(for: inner, on: .iPhoneDuo) == .iPhoneDuoInner)
    }

    @Test func anUnknownSizeShowsOnTheInnerDisplay() {
        #expect(ScreenshotHandDeviceSplit.device(for: nil, on: .iPhoneDuo) == .iPhoneDuoInner)
        #expect(ScreenshotHandDeviceSplit.device(for: PixelSize(width: 1, height: 1), on: .iPhoneDuo) == .iPhoneDuoInner)
    }

    @Test func otherDevicesKeepEveryScreenshot() {
        let sizes: [PixelSize?] = [PixelSize(width: 1320, height: 2868), nil, PixelSize(width: 1290, height: 2796)]
        #expect(ScreenshotHandDeviceSplit.count(of: sizes, on: .iPhone) == 3)
        #expect(ScreenshotHandDeviceSplit.device(for: nil, on: .watch) == .watch)
    }

    @Test func countsPerDuoDisplay() {
        let sizes: [PixelSize?] = [inner, outer, inner, inner, outer.rotated]
        #expect(ScreenshotHandDeviceSplit.count(of: sizes, on: .iPhoneDuoOuter) == 2)
        #expect(ScreenshotHandDeviceSplit.count(of: sizes, on: .iPhoneDuoInner) == 3)
        #expect(ScreenshotHandDeviceSplit.indices(of: sizes, on: .iPhoneDuoOuter) == [1, 4])
    }
}
