//
//  AnalyticsColumnsLayout.swift
//  Atlas
//

import SwiftUI

/// One row of an Analytics table: the name takes what the other columns
/// leave, and never less than `Metrics.analyticsNameMinWidth`. In a narrow
/// box the other columns give up width together, so a name wraps to a
/// second line instead of being cut. Every cell starts on the row's first
/// line.
struct AnalyticsColumnsLayout: Layout {
    /// The columns after the name.
    let widths: [CGFloat]
    var spacing: CGFloat = Spacing.small
    var nameMinimum: CGFloat = Metrics.analyticsNameMinWidth

    /// The other columns shrink to half at most: under that a number
    /// wouldn't read either.
    static let smallestScale: CGFloat = 0.5

    /// Every column's width in `total`, the name's first.
    static func columnWidths(total: CGFloat, others: [CGFloat], spacing: CGFloat, nameMinimum: CGFloat) -> [CGFloat] {
        let room = total - spacing * CGFloat(others.count)
        let wanted = others.reduce(0, +)
        guard wanted > 0, room - wanted < nameMinimum else { return [max(room - wanted, nameMinimum)] + others }
        let scale = max(smallestScale, (room - nameMinimum) / wanted)
        return [nameMinimum] + others.map { ($0 * scale).rounded(.down) }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout Void) -> CGSize {
        let total = proposal.replacingUnspecifiedDimensions(by: CGSize(width: idealWidth, height: 0)).width
        let row = measure(subviews, total: total.isFinite ? total : idealWidth)
        return CGSize(width: total.isFinite ? total : idealWidth, height: row.ascent + row.descent)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout Void) {
        let row = measure(subviews, total: bounds.width)
        var x = bounds.minX
        for (index, cell) in row.cells.enumerated() {
            // The name leads; the numbers end at their column's edge.
            let inset = index == 0 ? 0 : cell.column - cell.size.width
            subviews[index].place(
                at: CGPoint(x: x + inset, y: bounds.minY + row.ascent - cell.baseline), anchor: .topLeading,
                proposal: ProposedViewSize(width: cell.column, height: nil)
            )
            x += cell.column + spacing
        }
    }

    private struct Cell {
        var column: CGFloat
        var size: CGSize
        var baseline: CGFloat
    }

    private struct Row {
        var cells: [Cell]
        var ascent: CGFloat { cells.map(\.baseline).max() ?? 0 }
        var descent: CGFloat { cells.map { $0.size.height - $0.baseline }.max() ?? 0 }
    }

    private var idealWidth: CGFloat {
        nameMinimum + widths.reduce(0, +) + spacing * CGFloat(widths.count)
    }

    private func measure(_ subviews: Subviews, total: CGFloat) -> Row {
        let columns = Self.columnWidths(total: total, others: widths, spacing: spacing, nameMinimum: nameMinimum)
        return Row(cells: zip(subviews, columns).map { subview, column in
            let size = subview.dimensions(in: ProposedViewSize(width: column, height: nil))
            return Cell(column: column, size: CGSize(width: size.width, height: size.height), baseline: size[.firstTextBaseline])
        })
    }
}
