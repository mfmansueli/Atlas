//
//  AtlasMarkGeometry+MenuBarMotion.swift
//  Atlas
//

import CoreGraphics
import Foundation

extension AtlasMarkGeometry.MenuBar {
    /// The working loop (board 46, approved 26 Nov): a bright stretch with
    /// a fading tail laps the band, in front and then behind the globe,
    /// and the star glints as the head reaches the band's right end.
    /// Lengths are in SVG `pathLength` units: each half of the band is
    /// `halfLength` long, so a lap is 100.
    enum Loop {
        /// One lap.
        static let period: TimeInterval = 2.8
        /// The loop's frames a second (84 a lap).
        static let framesPerSecond: Double = 30

        /// Each half of the band: the front from the left end under the
        /// globe to the right end, the back from there over the top.
        static let halfLength: Double = 50

        /// The head's position, `p(t) = 100·t + A·(sin(2π(t − swingPhase)) + 1)`
        /// with `A = 100·speedSwing/(2π)` (≈ 5.09): faster in front,
        /// slower behind.
        static let speedSwing: Double = 0.32
        static let swingPhase: Double = 0.25

        /// Each segment is a dash `d` long with a gap of `100 − d`.
        static let dashLength: Double = 7

        /// Head, middle and tail, each `delay` behind the head.
        static let segments: [LoopSegment] = [
            LoopSegment(delay: 0, opacity: 1, frontWidth: 106, backWidth: 72),
            LoopSegment(delay: 7, opacity: 0.6, frontWidth: 98, backWidth: 66),
            LoopSegment(delay: 14, opacity: 0.28, frontWidth: 85, backWidth: 58),
        ]

        /// Behind the globe the segments show at 60% of their opacity, and
        /// only outside `workingBackOutside` (r 376).
        static let backOpacityFactor: CGFloat = 0.6

        /// Where the stretch rests with Reduce Motion: in front.
        static let stillTime: Double = 0.2

        /// The star glints as the head reaches the right end (p = 50, at
        /// t ≈ 0.407): scale (relative to the star at rest) and turn, at
        /// moments relative to that one, eased between each pair.
        static let glintPosition: Double = 50
        static let glintKeys: [GlintKey] = [
            GlintKey(offset: -0.07, scale: 1, rotation: 0),
            GlintKey(offset: 0.015, scale: 1.42, rotation: 18),
            GlintKey(offset: 0.09, scale: 1.12, rotation: 8),
            GlintKey(offset: 0.2, scale: 1, rotation: 0),
        ]
        static let glintEasing = UnitBezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1)
    }

    /// One of the stretch's three segments.
    struct LoopSegment: Hashable, Sendable {
        /// How far behind the head, along the lap.
        let delay: Double
        let opacity: CGFloat
        /// Stroke widths in front of the globe and behind it.
        let frontWidth: CGFloat
        let backWidth: CGFloat
    }

    /// A moment of the star's glint.
    struct GlintKey: Hashable, Sendable {
        /// Lap fraction from the moment the head reaches the right end.
        let offset: Double
        let scale: CGFloat
        /// Degrees.
        let rotation: CGFloat
    }

    /// The moves between states, played once.
    enum Transition {
        /// Work starts: the glyph dims 100% → 34% while the stretch enters
        /// at the left end. Work ends: the stretch finishes its lap, then
        /// the glyph comes back to 100%. Both in 0.28 s on this curve.
        static let dimDuration: TimeInterval = 0.28
        static let dimEasing = UnitBezier(x1: 0.2, y1: 0, x2: 0, y2: 1)

        /// Needs you: the star shrinks to nothing turning 45° (CSS `ease`)…
        static let starOutDuration: TimeInterval = 0.12
        static let starOutRotation: CGFloat = 45
        static let starOutEasing = UnitBezier(x1: 0.25, y1: 0.1, x2: 0.25, y2: 1)
        /// …then the dot grows from 0 to 1.22 in the first 55% and settles
        /// at 1, in 0.5 s.
        static let dotDuration: TimeInterval = 0.5
        static let dotPeakScale: CGFloat = 1.22
        static let dotPeakAt: Double = 0.55
        static let dotEasing = UnitBezier(x1: 0.3, y1: 0, x2: 0.2, y2: 1)
    }
}
