//
//  WordColumnsLayoutTests.swift
//  AtlasTests
//

import CoreGraphics
import Testing
@testable import Atlas

/// The table's columns: the same in every row, whatever is in them.
@MainActor
@Suite("WordColumnsLayout")
struct WordColumnsLayoutTests {
    @Test func theWordIsALittleWider() {
        let widths = WordColumnsLayout().widths(in: 310, count: 3)
        #expect(widths.map { $0.rounded() } == [110, 100, 100])
    }

    @Test(arguments: [CGFloat(200), 320, 460, 900])
    func theyFillTheRowAndPopularityKeepsRoomForItsBar(width: CGFloat) {
        let widths = WordColumnsLayout(hasPopularity: true).widths(in: width, count: 4)
        #expect(abs(widths.reduce(0, +) - width) < 0.5)
        #expect(widths[1] >= min(Metrics.popularityColumnMinWidth, width))
        #expect(!widths.contains { $0 < 0 })
    }

    @Test func numbersAloneAreEven() {
        #expect(WordColumnsLayout(hasPopularity: false, isEven: true).widths(in: 200, count: 2) == [100, 100])
        #expect(WordColumnsLayout().widths(in: 200, count: 0).isEmpty)
    }
}
