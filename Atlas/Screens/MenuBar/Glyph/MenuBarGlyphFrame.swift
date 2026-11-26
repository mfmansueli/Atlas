//
//  MenuBarGlyphFrame.swift
//  Atlas
//

import CoreGraphics

/// One picture of the menu bar glyph: the state it draws and where its
/// moving parts are. Equal frames draw the same image, so the menu bar
/// only gets a new one when something changed.
struct MenuBarGlyphFrame: Hashable, Sendable {
    typealias Mark = AtlasMarkGeometry.MenuBar

    /// The working loop's stretch.
    struct Stretch: Hashable, Sendable {
        /// Where in the lap, 0…1.
        var time: Double
        var clip: MenuBarWorkingLoop.Clip
        /// The stretch's own opacity: it fades as work ends.
        var opacity: CGFloat
        /// How much of the band's back half shows (0…1 of its 50%): it
        /// comes in as the glyph dims and goes as it brightens.
        var backBand: CGFloat
    }

    var state: MenuBarIconState
    /// The globe's opacity: 34% while working, 40% paused. The working
    /// star and stretch aren't dimmed with it.
    var glyphOpacity: CGFloat
    var stretch: Stretch?
    /// The star's scale relative to its size at rest, and its turn in
    /// degrees.
    var starScale: CGFloat
    var starRotation: CGFloat
    /// Needs you's dot (and the hole round it), relative to its size.
    var dotScale: CGFloat

    /// Each state at rest; Working with its stretch in front (Reduce
    /// Motion, or the animation turned off).
    static func still(_ state: MenuBarIconState) -> Self {
        switch state {
        case .idle, .cantConnect:
            Self(state: state, glyphOpacity: 1, stretch: nil, starScale: 1, starRotation: 0, dotScale: 0)
        case .working:
            working(time: Mark.Loop.stillTime)
        case .needsYou:
            Self(state: state, glyphOpacity: 1, stretch: nil, starScale: 0, starRotation: 0, dotScale: 1)
        case .paused:
            Self(state: state, glyphOpacity: Mark.pausedOpacity, stretch: nil, starScale: 1, starRotation: 0, dotScale: 0)
        }
    }

    /// Working with the stretch at `time` and the star glinting as the
    /// loop has it.
    static func working(
        time: Double, glyphOpacity: CGFloat = Mark.workingOpacity, clip: MenuBarWorkingLoop.Clip = .none,
        stretchOpacity: CGFloat = 1, backBand: CGFloat = 1
    ) -> Self {
        let glint = MenuBarWorkingLoop.glint(at: time)
        return Self(
            state: .working, glyphOpacity: glyphOpacity,
            stretch: Stretch(time: time, clip: clip, opacity: stretchOpacity, backBand: backBand),
            starScale: glint.scale, starRotation: glint.rotation, dotScale: 0
        )
    }

    /// Frame `frame` of the steady loop.
    static func loop(frame: Int) -> Self {
        working(time: MenuBarWorkingLoop.time(ofFrame: frame))
    }

    /// Which of the steady loop's frames this is, when it is one: those
    /// are drawn once, ahead.
    var loopFrame: Int? {
        guard state == .working, let stretch else { return nil }
        let count = MenuBarWorkingLoop.frameCount
        let index = Int((stretch.time * Double(count)).rounded()) % count
        return self == Self.loop(frame: index) ? index : nil
    }
}
