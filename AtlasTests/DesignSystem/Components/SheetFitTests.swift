//
//  SheetFitTests.swift
//  Atlas
//

import CoreGraphics
import Testing
@testable import Atlas

/// A sheet keeps its size in a large window and stays inside a small one.
@Suite("SheetFit")
struct SheetFitTests {
    @Test func aLargeWindowGivesThePreferredSize() {
        #expect(SheetFit.size(Metrics.templateGallerySize, in: CGSize(width: 1400, height: 900)) == Metrics.templateGallerySize)
        #expect(SheetFit.size(Metrics.templateGallerySize, in: nil) == Metrics.templateGallerySize)
    }

    @Test func theSmallestWindowKeepsTheFooterInside() {
        let size = SheetFit.size(Metrics.templateGallerySize, in: CGSize(width: 860, height: 560))
        #expect(size == CGSize(width: 820, height: 512))
    }
}
