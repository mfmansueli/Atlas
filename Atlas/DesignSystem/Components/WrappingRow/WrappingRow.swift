//
//  WrappingRow.swift
//  Atlas
//

import SwiftUI

/// One row of controls whose text takes the room that's left, the way a web
/// page's flex row does: every child keeps its own width, the ones marked
/// `growsInRow(minWidth:)` share the rest of their line, and what doesn't
/// fit goes on the next line. Nothing is cut: a text that grows wraps in
/// the width it gets. `FlowLayout` is for chips, which never grow.
struct WrappingRow: Layout {
    /// A child as the lines are worked out: its own width, or the least it
    /// takes when it grows.
    struct Item: Equatable {
        var width: CGFloat
        var grows = false
    }

    /// A line: its children, and the width each one gets.
    struct Line: Equatable {
        var indices: [Int] = []
        var widths: [CGFloat] = []
    }

    var spacing: CGFloat = Spacing.small
    var lineSpacing: CGFloat = Spacing.small
    /// The first child stays at the top of its line whatever is beside it,
    /// and what's shorter is centered on it. Off, everything is centered on
    /// the line.
    var pinsFirst = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let lines = lines(of: subviews, in: proposal.width)
        let heights = lines.map { height(of: $0, subviews: subviews) }
        let widest = lines.map { $0.widths.reduce(0, +) + spacing * CGFloat(max($0.widths.count - 1, 0)) }.max() ?? 0
        return CGSize(width: widest, height: heights.reduce(0, +) + lineSpacing * CGFloat(max(lines.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        var y = bounds.minY
        for line in lines(of: subviews, in: bounds.width) {
            let heights = zip(line.indices, line.widths).map { subviews[$0].sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }
            let lineHeight = heights.max() ?? 0
            let tops = Self.tops(of: heights, pinned: pinsFirst && line.indices.first == 0)
            var x = bounds.minX
            for (position, index) in line.indices.enumerated() {
                let width = line.widths[position]
                subviews[index].place(
                    at: CGPoint(x: x, y: y + tops[position]), anchor: .topLeading, proposal: ProposedViewSize(width: width, height: nil)
                )
                x += width + spacing
            }
            y += lineHeight + lineSpacing
        }
    }

    private func lines(of subviews: Subviews, in width: CGFloat?) -> [Line] {
        let items = subviews.map { subview in
            let ideal = subview.sizeThatFits(.unspecified).width
            guard let minWidth = subview[WrappingRowGrowth.self] else { return Item(width: ideal) }
            // Asked for its own size, the row is as wide as its text.
            return width == nil ? Item(width: ideal) : Item(width: min(ideal, minWidth), grows: true)
        }
        return Self.lines(of: items, in: width ?? .infinity, spacing: spacing)
    }

    private func height(of line: Line, subviews: Subviews) -> CGFloat {
        zip(line.indices, line.widths).map { subviews[$0].sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }.max() ?? 0
    }

    /// How far under its line's top each child is. `pinned` keeps the first
    /// at the top, with the shorter ones centered on it.
    static func tops(of heights: [CGFloat], pinned: Bool) -> [CGFloat] {
        guard let line = pinned ? heights.first : heights.max() else { return [] }
        return heights.map { max((line - $0) / 2, 0) }
    }

    /// Fills each line with what fits, then shares the rest of it between
    /// the children that grow. A child wider than a whole line gets the
    /// line's width.
    static func lines(of items: [Item], in width: CGFloat, spacing: CGFloat) -> [Line] {
        var lines: [Line] = []
        var line = Line()
        var used: CGFloat = 0
        for index in items.indices {
            let own = min(items[index].width, max(width, 0))
            let needed = line.indices.isEmpty ? own : used + spacing + own
            // Half a point: widths the screen rounds still fit.
            if needed > width + 0.5, !line.indices.isEmpty {
                lines.append(line)
                line = Line()
                used = own
            } else {
                used = needed
            }
            line.indices.append(index)
            line.widths.append(own)
        }
        if !line.indices.isEmpty { lines.append(line) }
        guard width.isFinite else { return lines }
        return lines.map { grown($0, items: items, in: width, spacing: spacing) }
    }

    private static func grown(_ line: Line, items: [Item], in width: CGFloat, spacing: CGFloat) -> Line {
        let growing = line.indices.indices.filter { items[line.indices[$0]].grows }
        let rest = width - line.widths.reduce(0, +) - spacing * CGFloat(line.widths.count - 1)
        guard !growing.isEmpty, rest > 0 else { return line }
        var line = line
        for position in growing {
            line.widths[position] += rest / CGFloat(growing.count)
        }
        return line
    }
}

#Preview {
    WrappingRow {
        Button("English (U.S.)") {}
        Text(verbatim: "You’re writing 1.4. Nobody sees it until you push it and Apple approves it.")
            .growsInRow(minWidth: 150)
        Button {} label: { Text(verbatim: "Accept 5 in English") }
        Button("Accept All Languages") {}
    }
    .frame(width: 520)
    .padding()
}
