//
//  AtlasMarkGeometry+MenuBar.swift
//  Atlas
//

import CoreGraphics

extension AtlasMarkGeometry {
    /// The menu bar glyph (board 46): the same globe drawn thicker so it
    /// reads at 18 pt, without the back halves. Same 1024 units.
    enum MenuBar {
        /// The glyph's side in the menu bar, in points.
        static let pointSize: CGFloat = 18

        /// The rim: r 300 (`globeRadius`), stroke 64, cut by the band (168)
        /// and by the thin orbit (110).
        static let rimWidth: CGFloat = 64
        static let bandCutWidth: CGFloat = 168
        static let thinOrbitCutWidth: CGFloat = 110
        /// The thin orbit's front half: stroke 54, cut by the band (168).
        static let thinOrbitWidth: CGFloat = 54
        /// The band's front half.
        static let bandWidth: CGFloat = 92
        /// The star at `starCenter`, 1.55 times the icon's.
        static let starScale: CGFloat = 1.55

        // MARK: Working

        /// The glyph's opacity while working.
        static let workingOpacity: CGFloat = 0.34
        /// The band's back half while working: half the glyph's opacity,
        /// stroke 76, only outside r 376.
        static let workingBackOpacityFactor: CGFloat = 0.5
        static let workingBackWidth: CGFloat = 76
        static let workingBackOutside: CGFloat = 376

        // MARK: Needs you

        /// The star becomes a dot of r 104 at `starCenter`, with a hole of
        /// r 150 round it.
        static let needsYouDotRadius: CGFloat = 104
        static let needsYouHoleRadius: CGFloat = 150

        // MARK: Paused

        /// The glyph at 40% with two pause bars.
        static let pausedOpacity: CGFloat = 0.4
        static let pauseBars = [
            CGRect(x: -112, y: -125, width: 78, height: 250),
            CGRect(x: 34, y: -125, width: 78, height: 250),
        ]
        static let pauseBarRadius: CGFloat = 22

        // MARK: Can't connect

        /// A slash from (−400, 400) to (400, −400), width 70, with a cut
        /// of 190 round it.
        static let slashStart = CGPoint(x: -400, y: 400)
        static let slashEnd = CGPoint(x: 400, y: -400)
        static let slashWidth: CGFloat = 70
        static let slashCutWidth: CGFloat = 190
    }
}
