//
//  ChartBalloonMarksTests.swift
//  AtlasTests
//

import CoreGraphics
import Testing
@testable import Atlas

/// The mark a chart's balloon describes: under the pointer, or the next one
/// the keyboard or VoiceOver moves to.
@Suite("Charts · which mark a balloon describes")
struct ChartBalloonMarksTests {
    private struct Mark: Identifiable, Equatable {
        var id: Int
    }

    private let marks = ChartBalloonMarks(marks: [Mark(id: 1), Mark(id: 2), Mark(id: 4)])

    /// Ten points each, where its number says: none for 3.
    private func column(_ mark: Mark) -> ClosedRange<CGFloat>? {
        let start = CGFloat(mark.id) * 10
        return start...(start + 10)
    }

    @Test func thePointerFindsTheColumnItIsIn() {
        #expect(marks.mark(at: 12, column: column)?.id == 1)
        #expect(marks.mark(at: 20, column: column)?.id == 2, "An edge belongs to the next mark")
        #expect(marks.mark(at: 35, column: column) == nil, "Between two columns")
        #expect(marks.mark(at: 5, column: column) == nil)
        #expect(marks.mark(at: 50, column: column) == nil)
        #expect(marks.mark(at: 12) { _ in nil } == nil, "A mark the chart can't place")
    }

    @Test func voiceOverMovesMarkByMarkAndStopsAtTheEnds() {
        #expect(marks.mark(from: nil, step: -1)?.id == 4, "It starts at the newest")
        #expect(marks.mark(from: 4, step: -1)?.id == 2)
        #expect(marks.mark(from: 4, step: 1)?.id == 4)
        #expect(marks.mark(from: 1, step: -1)?.id == 1)
        #expect(marks.mark(9) == nil, "A mark the chart no longer has shows nothing")
        #expect(marks.mark(nil) == nil)
    }

    @Test func rangesStartAtTheFirst() {
        #expect(ChartBalloonMarks(marks: marks.marks, startsAtEnd: false).mark(from: nil, step: 1)?.id == 1)
    }

    /// Tab enters the chart at the mark the arrows would start from.
    @Test func theKeyboardEntersAtTheStart() {
        #expect(marks.start?.id == 4)
        #expect(ChartBalloonMarks(marks: marks.marks, startsAtEnd: false).start?.id == 1)
        #expect(ChartBalloonMarks<Mark>(marks: []).start == nil)
    }

    @Test func aChartWithoutMarksHasNoBalloon() {
        #expect(ChartBalloonMarks<Mark>(marks: []).mark(from: nil, step: 1) == nil)
    }
}
