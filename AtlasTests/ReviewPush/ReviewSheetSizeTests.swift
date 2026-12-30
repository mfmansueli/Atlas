//
//  ReviewSheetSizeTests.swift
//  AtlasTests
//

import CoreGraphics
import Testing
@testable import Atlas

@Suite("Review & Push's size")
struct ReviewSheetSizeTests {
    @Test(arguments: [860, 713, 1400] as [CGFloat])
    func aTallWindowKeepsItsOwnSize(windowHeight: CGFloat) {
        let size = ReviewSheetSize(showsImages: false, windowHeight: windowHeight)
        #expect(size.width == 800)
        #expect(size.height == 660)
    }

    @Test func imagesGetMoreRoom() {
        let size = ReviewSheetSize(showsImages: true, windowHeight: 860)
        #expect(size.width == 860)
        #expect(size.height == 690)
    }

    @Test(arguments: [false, true], [560, 600, 700] as [CGFloat])
    func aLowWindowMakesItShorter(showsImages: Bool, windowHeight: CGFloat) {
        let size = ReviewSheetSize(showsImages: showsImages, windowHeight: windowHeight)
        #expect(size.height == windowHeight - Metrics.reviewSheetWindowMargin)
        #expect(size.width <= Metrics.minimumWindowWidth)
    }

    /// Until the window under it is known, it fits the smallest one.
    @Test func anUnknownWindowIsTheSmallest() {
        let unknown = ReviewSheetSize(showsImages: false, windowHeight: nil)
        #expect(unknown.height == ReviewSheetSize(showsImages: false, windowHeight: Metrics.minimumWindowHeight).height)
    }

    /// Restore Previous Screenshots… opens over it, from the same top.
    @Test func theRestoreSheetIsNeverTallerThanTheOneUnderIt() {
        #expect(ReviewSheetSize(showsImages: true, windowHeight: 860).restoreHeight == 540)
        let low = ReviewSheetSize(showsImages: true, windowHeight: 560)
        #expect(low.restoreHeight == low.height)
    }
}
