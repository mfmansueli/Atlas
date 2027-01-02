//
//  AdaptiveGridLayoutTests.swift
//  AtlasTests
//

import CoreGraphics
import Testing
@testable import Atlas

/// The Overview's cards: as many columns of at least 270 points as fit,
/// sharing the width, and one column however narrow.
@Suite("Adaptive grid layout")
struct AdaptiveGridLayoutTests {
    @Test func asManyColumnsAsFitAtTheMinimum() {
        #expect(AdaptiveGridLayout.columnCount(width: 1050, minimumWidth: 270, spacing: 14) == 3)
        #expect(AdaptiveGridLayout.columnCount(width: 838, minimumWidth: 270, spacing: 14) == 3)
        #expect(AdaptiveGridLayout.columnCount(width: 837, minimumWidth: 270, spacing: 14) == 2)
        #expect(AdaptiveGridLayout.columnCount(width: 200, minimumWidth: 270, spacing: 14) == 1)
        #expect(AdaptiveGridLayout.columnCount(width: 0, minimumWidth: 270, spacing: 14) == 1)
    }

    /// SwiftUI asks how wide the cards could get with a width that has no
    /// end: that once crashed Pricing's offer results.
    @Test func aWidthWithNoEndDoesntCrash() {
        let most = AdaptiveGridLayout.mostColumns
        #expect(AdaptiveGridLayout.columnCount(width: .infinity, minimumWidth: 270, spacing: 14) == most)
        #expect(AdaptiveGridLayout.columnCount(width: .greatestFiniteMagnitude, minimumWidth: 270, spacing: 14) == most)
        #expect(AdaptiveGridLayout.columnCount(width: .nan, minimumWidth: 270, spacing: 14) == most)
        #expect(AdaptiveGridLayout.columnWidth(width: .infinity, columns: most, spacing: 14) == .infinity)
    }

    /// Three versions of a page share the row instead of leaving columns
    /// empty; more than fit go to the next row.
    @Test func fewCardsCanFillTheRow() {
        let filling = AdaptiveGridLayout(minimumWidth: 168, spacing: 14, fillsRow: true)
        #expect(filling.columns(in: 904, count: 3) == 3)
        #expect(filling.columns(in: 904, count: 9) == 5)
        #expect(filling.columns(in: 300, count: 3) == 1)
        #expect(filling.columns(in: 904, count: 0) == 1)
        #expect(AdaptiveGridLayout(minimumWidth: 168, spacing: 14).columns(in: 904, count: 3) == 5)
    }

    @Test func columnsShareTheWidth() {
        #expect(AdaptiveGridLayout.columnWidth(width: 838, columns: 3, spacing: 14) == 270)
        #expect(AdaptiveGridLayout.columnWidth(width: 200, columns: 1, spacing: 14) == 200)
        #expect(AdaptiveGridLayout.columnWidth(width: 10, columns: 3, spacing: 14) == 0)
    }
}
