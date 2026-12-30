//
//  WrappingRowTests.swift
//  AtlasTests
//

import CoreGraphics
import Testing
@testable import Atlas

/// The version bar's row: the text takes the room that's left, and what
/// doesn't fit goes on the next line instead of being cut.
@MainActor
@Suite("Wrapping row")
struct WrappingRowTests {
    private typealias Item = WrappingRow.Item
    private typealias Line = WrappingRow.Line

    /// Picker, text, two buttons.
    private let bar = [Item(width: 220), Item(width: 150, grows: true), Item(width: 140), Item(width: 210)]

    @Test func theTextTakesWhatsLeft() {
        let lines = WrappingRow.lines(of: bar, in: 900, spacing: 8)
        #expect(lines == [Line(indices: [0, 1, 2, 3], widths: [220, 900 - 220 - 140 - 210 - 24, 140, 210])])
    }

    @Test func whatDoesntFitGoesOnTheNextLine() {
        let lines = WrappingRow.lines(of: bar, in: 584, spacing: 8)
        #expect(lines.map(\.indices) == [[0, 1, 2], [3]])
        #expect(lines[0].widths == [220, 584 - 220 - 140 - 16, 140])
        // Nothing grows there, so it keeps its own width.
        #expect(lines[1].widths == [210])
    }

    @Test func oneWiderThanTheLineGetsTheLine() {
        let lines = WrappingRow.lines(of: [Item(width: 700), Item(width: 100)], in: 500, spacing: 8)
        #expect(lines == [Line(indices: [0], widths: [500]), Line(indices: [1], widths: [100])])
    }

    @Test func severalShareTheRest() {
        let lines = WrappingRow.lines(of: [Item(width: 100, grows: true), Item(width: 100, grows: true)], in: 308, spacing: 8)
        #expect(lines == [Line(indices: [0, 1], widths: [150, 150])])
    }

    /// The version bar's language picker: two lines of text or five, it
    /// stays where it is, with the buttons beside it.
    @Test func thePinnedFirstChildNeverMoves() {
        #expect(WrappingRow.tops(of: [40, 34, 28], pinned: true) == [0, 3, 6])
        #expect(WrappingRow.tops(of: [40, 80, 28], pinned: true) == [0, 0, 6])
        #expect(WrappingRow.tops(of: [40, 80, 28], pinned: false) == [20, 0, 26])
        #expect(WrappingRow.tops(of: [], pinned: true).isEmpty)
    }

    @Test func askedForItsOwnSizeNothingGrowsOrWraps() {
        let lines = WrappingRow.lines(of: bar, in: .infinity, spacing: 8)
        #expect(lines == [Line(indices: [0, 1, 2, 3], widths: [220, 150, 140, 210])])
        #expect(WrappingRow.lines(of: [], in: 300, spacing: 8).isEmpty)
    }
}
