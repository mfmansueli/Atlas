//
//  ChartPendingHatch.swift
//  Atlas
//

import AppKit
import SwiftUI

/// `chart.pending` (README-DS §18.1): the days whose numbers are still
/// arriving (Apple's newest 3) drawn as a 45° hatch in `label3` instead
/// of a colour, so a short last bar never reads as a drop. A `ShapeStyle`,
/// so it fills a Swift Charts mark (`.foregroundStyle(Palette.chartPending)`)
/// or any shape (`.fill(Palette.chartPending)`). It follows the
/// appearance and Increase Contrast through `label3`. Values are
/// `design-tokens.json → loop.chartPending`.
struct ChartPendingHatch: ShapeStyle {
    /// The lines rise at this angle, in degrees.
    static let angle: Double = 45
    static let lineWidth: CGFloat = 1
    /// From one line to the next, along the x axis.
    static let spacing: CGFloat = 4
    /// How many of the newest days are still arriving.
    static let newestDays = 3

    func resolve(in environment: EnvironmentValues) -> ImagePaint {
        let color = Palette.label3.resolve(in: environment)
        let tile = Self.tile(color: NSColor(cgColor: color.cgColor) ?? .tertiaryLabelColor)
        return ImagePaint(image: Image(nsImage: tile))
    }

    /// One tile of the hatch, `spacing` square, that repeats without a
    /// seam: the 45° line through it and its neighbours' ends in the
    /// corners.
    static func tile(color: NSColor) -> NSImage {
        let side = spacing
        return NSImage(size: NSSize(width: side, height: side), flipped: false) { _ in
            color.setStroke()
            for offset in [-side, 0, side] {
                let path = NSBezierPath()
                path.lineWidth = lineWidth
                path.move(to: NSPoint(x: offset, y: 0))
                path.line(to: NSPoint(x: offset + side, y: side))
                path.stroke()
            }
            return true
        }
    }

    /// The indices of `count` days (oldest first) that are still arriving.
    static func pendingIndices(dayCount count: Int) -> Range<Int> {
        max(0, count - newestDays)..<max(0, count)
    }
}
