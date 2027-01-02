//
//  ScreenshotDeviceThumbnailTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// The sizes of README-DS §30: each device's screenshots on the page, in a
/// small window too, and the empty slot after them.
@Suite("Screenshot device thumbnails")
struct ScreenshotDeviceThumbnailTests {
    @Test func macAndVisionProLieDown() {
        #expect(ScreenshotDeviceThumbnail.width(for: .mac) == 232)
        #expect(ScreenshotDeviceThumbnail.height(for: .mac, size: nil) == 145)
        #expect(ScreenshotDeviceThumbnail.width(for: .visionPro) == 248)
        #expect(abs(ScreenshotDeviceThumbnail.height(for: .visionPro, size: nil) - 139.5) <= 0.5)
        #expect(ScreenshotDeviceThumbnail.style(for: .mac) == .window)
        #expect(ScreenshotDeviceThumbnail.cornerRadius(for: .visionPro) == 10)
    }

    @Test func threeFitInARowInASmallWindow() {
        #expect(ScreenshotDeviceThumbnail.width(for: .mac, isCompact: true) == 186)
        #expect(ScreenshotDeviceThumbnail.height(for: .mac, size: nil, isCompact: true) == 116)
        #expect(ScreenshotDeviceThumbnail.width(for: .visionPro, isCompact: true) == 186)
        #expect(ScreenshotDeviceThumbnail.height(for: .visionPro, size: nil, isCompact: true) == 105)
        // The others stay as they are.
        #expect(ScreenshotDeviceThumbnail.width(for: .watch, isCompact: true) == 124)
        #expect(ScreenshotDeviceThumbnail.width(for: .iPhone, isCompact: true) == ScreenshotDeviceThumbnail.width(for: .iPhone))
    }

    @Test func appleWatchIsOnBlackWithItsOwnCorner() {
        #expect(ScreenshotDeviceThumbnail.width(for: .watch) == 124)
        #expect(ScreenshotDeviceThumbnail.height(for: .watch, size: nil) == 151)
        #expect(ScreenshotDeviceThumbnail.cornerRadius(for: .watch) == 22)
        #expect(ScreenshotDeviceThumbnail.style(for: .watch) == .watch)
    }

    @Test func theEmptySlotIsTheSizeOfAScreenshot() {
        #expect(ScreenshotDeviceThumbnail.addTileWidth(for: .mac) == 232)
        #expect(ScreenshotDeviceThumbnail.addTileWidth(for: .visionPro, isCompact: true) == 186)
        #expect(ScreenshotDeviceThumbnail.addTileWidth(for: .watch) == 142)
        #expect(ScreenshotDeviceThumbnail.addTileWidth(for: .iPhone) == 112)
    }
}
