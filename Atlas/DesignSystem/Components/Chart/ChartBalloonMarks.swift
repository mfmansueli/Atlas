//
//  ChartBalloonMarks.swift
//  Atlas
//

import CoreGraphics

/// Which of a chart's marks the balloon describes: the one whose column the
/// pointer is over, or the next one the keyboard or VoiceOver moves to.
struct ChartBalloonMarks<Mark: Identifiable> {
    let marks: [Mark]
    /// Where the keyboard and VoiceOver start: at the newest day, or at the
    /// first range.
    var startsAtEnd = true

    /// The mark they start at.
    var start: Mark? { startsAtEnd ? marks.last : marks.first }

    /// nil when the chart no longer has it, e.g. a day of another period.
    func mark(_ id: Mark.ID?) -> Mark? {
        marks.first { $0.id == id }
    }

    /// The mark whose column has `x`; nil between columns.
    func mark(at x: CGFloat, column: (Mark) -> ClosedRange<CGFloat>?) -> Mark? {
        marks.first { mark in
            column(mark).map { x >= $0.lowerBound && x < $0.upperBound } ?? false
        }
    }

    /// The mark `step` from `id`: the start when none shows, and the first
    /// or last at either end.
    func mark(from id: Mark.ID?, step: Int) -> Mark? {
        guard let index = marks.firstIndex(where: { $0.id == id }) else { return start }
        return marks[min(max(index + step, 0), marks.count - 1)]
    }
}
