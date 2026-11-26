//
//  MenuBarGlyphPlayer.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// What the menu bar glyph shows from moment to moment (board 46), apart
/// from AppKit: told the icon's state as it changes, it plays the working
/// loop and the moves between states, and hands out the frame for any
/// moment. Times are seconds on one clock (the controller's uptime).
///
/// - Work starts: the glyph dims to 34% in 0.28 s while the stretch enters
///   at the band's left end.
/// - Work ends: the stretch finishes the lap it's on, then leaves at the
///   left end as the glyph comes back to 100% in 0.28 s. If something
///   needs the person, the dot comes then.
/// - Needs you appears: the star shrinks away turning 45°, then the dot
///   pops in. Once.
/// - Without animation (Reduce Motion, or the setting off) everything is
///   still, and Working shows its stretch in front.
struct MenuBarGlyphPlayer: Hashable, Sendable {
    typealias Loop = AtlasMarkGeometry.MenuBar.Loop
    typealias Transition = AtlasMarkGeometry.MenuBar.Transition

    enum Phase: Hashable, Sendable {
        case still(MenuBarIconState)
        /// The loop, its lap 0 starting at `since`.
        case working(since: TimeInterval)
        /// Work ended: the loop runs until `lapEnd`, then the glyph
        /// brightens and `then` follows.
        case finishing(since: TimeInterval, lapEnd: TimeInterval, then: MenuBarIconState)
        /// The star gives way to the dot.
        case showingDot(since: TimeInterval)
    }

    /// The state last asked for.
    private(set) var state: MenuBarIconState
    private(set) var phase: Phase

    /// Starts still on `state`, as the icon first appears.
    init(state: MenuBarIconState = .idle) {
        self.state = state
        phase = .still(state)
    }

    /// Whether frames change with time; the controller's timer runs only
    /// then.
    var isMoving: Bool {
        if case .still = phase { false } else { true }
    }

    static var dotMoveDuration: TimeInterval {
        Transition.starOutDuration + Transition.dotDuration
    }

    /// Asks for `state` from `now` on.
    mutating func show(_ state: MenuBarIconState, animated: Bool, at now: TimeInterval) {
        self.state = state
        guard animated else {
            phase = .still(state)
            return
        }
        settle(at: now)
        switch (phase, state) {
        case (.working, .working), (.showingDot, .needsYou), (.still(.needsYou), .needsYou):
            break
        case (.still(.working), .working):
            // Animation was off: carry on from the still stretch, already dim.
            phase = .working(since: now - (1 + Loop.stillTime) * Loop.period)
        case let (.finishing(since, lapEnd, _), .working):
            phase = now < lapEnd ? .working(since: since) : .working(since: now)
        case (_, .working):
            phase = .working(since: now)
        case let (.working(since), _):
            phase = .finishing(since: since, lapEnd: Self.lapEnd(since: since, now: now), then: state)
        case let (.finishing(since, lapEnd, _), _):
            phase = .finishing(since: since, lapEnd: lapEnd, then: state)
        case (_, .needsYou):
            phase = .showingDot(since: now)
        default:
            phase = .still(state)
        }
    }

    /// The frame at `now`, moving on from a move that has played out.
    mutating func frame(at now: TimeInterval) -> MenuBarGlyphFrame {
        settle(at: now)
        switch phase {
        case let .still(state):
            return .still(state)
        case let .working(since):
            return Self.workingFrame(elapsed: now - since)
        case let .finishing(since, lapEnd, _):
            guard now >= lapEnd else { return Self.workingFrame(elapsed: now - since) }
            return Self.leavingFrame(elapsed: now - lapEnd)
        case let .showingDot(since):
            return Self.dotFrame(elapsed: now - since)
        }
    }

    /// Ends the moves that are over at `now`.
    private mutating func settle(at now: TimeInterval) {
        if case let .finishing(_, lapEnd, then) = phase, now >= lapEnd + Transition.dimDuration {
            phase = then == .needsYou ? .showingDot(since: lapEnd + Transition.dimDuration) : .still(then)
        }
        if case let .showingDot(since) = phase, now >= since + Self.dotMoveDuration {
            phase = .still(.needsYou)
        }
    }

    /// The end of the lap running at `now`: at least the first.
    static func lapEnd(since: TimeInterval, now: TimeInterval) -> TimeInterval {
        let laps = max(1, ((now - since) / Loop.period).rounded(.up))
        return since + laps * Loop.period
    }

    // MARK: - Frames

    /// The loop's frame number `elapsed` seconds in, on the 30 fps grid.
    private static func tick(_ elapsed: TimeInterval) -> Int {
        Int((max(0, elapsed) * Loop.framesPerSecond).rounded(.down))
    }

    private static func workingFrame(elapsed: TimeInterval) -> MenuBarGlyphFrame {
        let tick = tick(elapsed), count = MenuBarWorkingLoop.frameCount
        let seconds = Double(tick) / Loop.framesPerSecond
        let dim = CGFloat(Transition.dimEasing.value(at: seconds / Transition.dimDuration))
        let dimmed = AtlasMarkGeometry.MenuBar.workingOpacity
        let time = MenuBarWorkingLoop.time(ofFrame: tick)
        // Once dim and with the whole stretch in, it's a frame of the steady loop.
        let entering = tick < count && !MenuBarWorkingLoop.hasEntered(at: time)
        return .working(
            time: time, glyphOpacity: dim < 1 ? 1 + (dimmed - 1) * dim : dimmed,
            clip: entering ? .enteredOnly : .none, backBand: dim
        )
    }

    /// After the last lap: the stretch goes on, leaving at the left end and
    /// fading, as the glyph brightens.
    private static func leavingFrame(elapsed: TimeInterval) -> MenuBarGlyphFrame {
        let tick = tick(elapsed)
        let seconds = Double(tick) / Loop.framesPerSecond
        let fade = CGFloat(Transition.dimEasing.value(at: seconds / Transition.dimDuration))
        let dim = AtlasMarkGeometry.MenuBar.workingOpacity
        return .working(
            time: MenuBarWorkingLoop.time(ofFrame: tick), glyphOpacity: dim + (1 - dim) * fade,
            clip: .leavingOnly, stretchOpacity: 1 - fade, backBand: 1 - fade
        )
    }

    private static func dotFrame(elapsed: TimeInterval) -> MenuBarGlyphFrame {
        var frame = MenuBarGlyphFrame.still(.needsYou)
        let seconds = Double(tick(elapsed)) / Loop.framesPerSecond
        if seconds < Transition.starOutDuration {
            let progress = CGFloat(Transition.starOutEasing.value(at: seconds / Transition.starOutDuration))
            frame.starScale = 1 - progress
            frame.starRotation = Transition.starOutRotation * progress
            frame.dotScale = 0
        } else {
            frame.dotScale = dotScale(at: (seconds - Transition.starOutDuration) / Transition.dotDuration)
        }
        return frame
    }

    /// The dot's scale `progress` (0…1) of the way through its pop: up to
    /// 1.22 at 55%, then back to 1.
    static func dotScale(at progress: Double) -> CGFloat {
        let peak = Transition.dotPeakScale, peakAt = Transition.dotPeakAt
        guard progress < 1 else { return 1 }
        if progress < peakAt {
            return peak * CGFloat(Transition.dotEasing.value(at: progress / peakAt))
        }
        return peak + (1 - peak) * CGFloat(Transition.dotEasing.value(at: (progress - peakAt) / (1 - peakAt)))
    }
}
