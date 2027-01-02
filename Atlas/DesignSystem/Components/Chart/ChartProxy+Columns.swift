//
//  ChartProxy+Columns.swift
//  Atlas
//

import Charts
import Foundation

/// The part of the plot each mark answers for, its whole height, in the
/// plot's own points; nil for a mark the chart can't place.
extension ChartProxy {
    /// A bar that runs from `start` to `end`.
    func column(from start: Date, to end: Date) -> ClosedRange<CGFloat>? {
        guard let first = place(start) else { return nil }
        let last = place(end) ?? first
        return min(first, last)...max(first, last)
    }

    /// A line's point: half the way to the points `days` before and after it.
    func column(around date: Date, days: Int = 1) -> ClosedRange<CGFloat>? {
        guard let center = place(date) else { return nil }
        let step = TimeInterval(days) * 86400
        // The first and last points have a neighbour on one side only.
        let neighbour = place(date.addingTimeInterval(step)) ?? place(date.addingTimeInterval(-step)) ?? center
        let half = abs(neighbour - center) / 2
        return (center - half)...(center + half)
    }

    /// The bars of one name along the axis. Charts stops the app when it's
    /// asked for the range of a name it doesn't have, so its place comes first.
    func column(named name: String) -> ClosedRange<CGFloat>? {
        place(name) == nil ? nil : positionRange(forX: name)
    }

    /// Without a place for a value, Charts answers "not a number", which
    /// makes no range.
    private func place(_ value: some Plottable) -> CGFloat? {
        position(forX: value).flatMap { $0.isFinite ? $0 : nil }
    }
}
