//
//  MenuBarWorkingLoop.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// The working loop's arithmetic (board 46), apart from any drawing: where
/// the stretch's head is at a moment of the lap, each segment's SVG dash
/// offsets, which parts of each half of the band a segment covers, and
/// the star's glint. `t` runs 0…1 over one lap.
enum MenuBarWorkingLoop {
    typealias Loop = AtlasMarkGeometry.MenuBar.Loop

    /// Which part of the stretch shows while it comes in or leaves.
    enum Clip: Hashable, Sendable {
        /// All of it.
        case none
        /// The first lap: only what has passed the left end, so the
        /// stretch enters there.
        case enteredOnly
        /// After the last lap: only what hasn't reached the left end
        /// again, so the stretch leaves there.
        case leavingOnly
    }

    /// One lap's frames (84: 2.8 s at 30 fps).
    static var frameCount: Int {
        Int((Loop.period * Loop.framesPerSecond).rounded())
    }

    static var lapLength: Double {
        Loop.halfLength * 2
    }

    /// `A = 100·0.32/(2π)`, about 5.09.
    static var amplitude: Double {
        lapLength * Loop.speedSwing / (2 * .pi)
    }

    /// The moment of frame `frame` (wrapping round), 0…1.
    static func time(ofFrame frame: Int) -> Double {
        let count = frameCount
        return Double(((frame % count) + count) % count) / Double(count)
    }

    /// The head's position along the lap: 0 at the left end, 50 at the
    /// right end, 100 back at the left.
    static func position(at time: Double) -> Double {
        lapLength * time + amplitude * (sin(2 * .pi * (time - Loop.swingPhase)) + 1)
    }

    /// The SVG `stroke-dashoffset` of `segment` on the front half:
    /// `d − (p − delay)`.
    static func frontOffset(_ segment: AtlasMarkGeometry.MenuBar.LoopSegment, at time: Double) -> Double {
        Loop.dashLength - (position(at: time) - segment.delay)
    }

    /// On the back half, which starts where the front ends:
    /// `d + 50 − (p − delay)`.
    static func backOffset(_ segment: AtlasMarkGeometry.MenuBar.LoopSegment, at time: Double) -> Double {
        Loop.dashLength + Loop.halfLength - (position(at: time) - segment.delay)
    }

    /// What of a `d, 100 − d` dash at SVG offset `offset` lies on a half
    /// (0…50): the dashes cover `[100k − offset, 100k − offset + d]`.
    static func dashRanges(offset: Double) -> [ClosedRange<Double>] {
        let start = -offset
        return (-2...2).compactMap { lap in
            let low = max(0, start + lapLength * Double(lap))
            let high = min(Loop.halfLength, start + lapLength * Double(lap) + Loop.dashLength)
            return high - low > minimumLength ? low...high : nil
        }
    }

    /// Shorter than this is rounding, not a dash: drawn, its round caps
    /// would make a dot.
    private static let minimumLength = 1e-9

    /// The parts of `segment` on `half` at `time`, as fractions (0…1) of
    /// the half's length: where its dash offsets put it, less what `clip`
    /// hides.
    static func ranges(
        _ segment: AtlasMarkGeometry.MenuBar.LoopSegment, on half: GlobeBand.Half, at time: Double, clip: Clip = .none
    ) -> [ClosedRange<Double>] {
        // The dash along the lap, unwrapped: it ends at `p − delay`, which
        // is below 0 until the segment has passed the left end. On the
        // front this is `[−frontOffset, −frontOffset + d]`; the back
        // starts 50 later.
        let lead = position(at: time) - segment.delay
        var low = lead - Loop.dashLength, high = lead
        switch clip {
        case .none: break
        case .enteredOnly: low = max(low, 0)
        case .leavingOnly: high = min(high, 0)
        }
        guard high > low else { return [] }
        let halfStart = half == .front ? 0 : Loop.halfLength
        return (-2...2).compactMap { lap in
            let shift = lapLength * Double(lap) - halfStart
            let lower = max(0, low + shift), upper = min(Loop.halfLength, high + shift)
            return upper - lower > minimumLength ? (lower / Loop.halfLength)...(upper / Loop.halfLength) : nil
        }
    }

    /// Whether the whole stretch, tail too, has passed the left end by
    /// `time` of the first lap.
    static func hasEntered(at time: Double) -> Bool {
        let lastDelay = Loop.segments.map(\.delay).max() ?? 0
        return position(at: time) >= lastDelay + Loop.dashLength
    }

    /// When the head reaches the right end (`p = 50`), about 0.407.
    static let glintTime: Double = {
        var low = 0.0, high = 1.0
        for _ in 0..<60 {
            let middle = (low + high) / 2
            if position(at: middle) < Loop.glintPosition { low = middle } else { high = middle }
        }
        return (low + high) / 2
    }()

    /// The star's scale (relative to its size at rest) and turn (degrees)
    /// at `time`.
    static func glint(at time: Double) -> (scale: CGFloat, rotation: CGFloat) {
        let keys = Loop.glintKeys
        guard let first = keys.first, let last = keys.last else { return (1, 0) }
        // From the glint, wrapped to −0.5…0.5 of a lap.
        var offset = (time - glintTime).truncatingRemainder(dividingBy: 1)
        if offset < -0.5 { offset += 1 } else if offset >= 0.5 { offset -= 1 }
        guard offset > first.offset, offset < last.offset else { return (first.scale, first.rotation) }
        guard let index = keys.indices.dropLast().last(where: { keys[$0].offset <= offset }) else { return (1, 0) }
        let previous = keys[index], next = keys[index + 1]
        let progress = CGFloat(Loop.glintEasing.value(at: (offset - previous.offset) / (next.offset - previous.offset)))
        return (
            previous.scale + (next.scale - previous.scale) * progress,
            previous.rotation + (next.rotation - previous.rotation) * progress
        )
    }
}
