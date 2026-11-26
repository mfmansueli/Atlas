//
//  WelcomeMotion.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// Where everything in the welcome header is `time` seconds in, from the
/// motion table of 26 Nov (board 45 and the icon board). Time 0 is the
/// icon: the meridian at its 128 units, the star and the thin orbit at
/// rest, the mark at its place. From there two meridians a quarter turn
/// apart turn the globe (24 s a turn), two groups of three tiles ride the
/// band (one lap in 16 s), the star glints as a group reaches the band's
/// end below it (every 8 s), the thin orbit leans now and then (7.5 s out
/// of every 17), and the whole mark floats 11 points. `pace` 2 is "Reading
/// your apps…": the tiles at double speed, the rest at its own. `isStill`
/// (Reduce Motion) is the icon whatever the time, without the tiles. All
/// in the icon's 1024-unit square, centred, y down.
struct WelcomeMotion: Hashable, Sendable {
    var time: TimeInterval
    var pace: Double = 1
    var isStill = false

    struct Tile: Hashable, Sendable {
        /// Along the band, before the band's −24° turn.
        var x: Double
        var y: Double
        /// −1…1: the tile faces you at ±1 and is a sliver at either end.
        var widthScale: Double
        /// In front of the globe (the band's lower half).
        var isFront: Bool
    }

    struct Meridian: Hashable, Sendable {
        /// The ellipse's half width: 300·|sin θ|.
        var rx: Double
        var opacity: Double
        var width: CGFloat
    }

    struct Star: Hashable, Sendable {
        /// Relative to the icon's star, and degrees about its centre.
        var scale: Double
        var rotation: Double
        var haloScale: Double
        var haloOpacity: Double

        static let rest = Star(scale: 1, rotation: 0, haloScale: WelcomeMotion.haloStartScale, haloOpacity: 0)
    }

    struct Orbit: Hashable, Sendable {
        /// Degrees, on top of its own 38°.
        var lean: Double
        /// The ellipse's height, relative to the icon's.
        var openness: Double

        static let rest = Orbit(lean: 0, openness: 1)
    }

    // MARK: - The motion table

    /// The globe: one turn, at a constant speed.
    static let turn: TimeInterval = 24
    /// Where the turn starts: the angle whose meridian is the icon's,
    /// 300·sin θ = 128 (θ ≈ 25.3°).
    static let startAngle = asin(Double(AtlasMarkGeometry.meridianRadii.width / AtlasMarkGeometry.globeRadius))
    /// A meridian fades out as it widens toward the rim: opacity =
    /// min(1, 2.4·(1 − |sin θ|)).
    static let meridianFade = 2.4

    /// The tiles: one lap of the band, at pace 1.
    static let lap: TimeInterval = 16
    /// Tiles in a group, seconds apart along the band.
    static let tileSpacing: TimeInterval = 1.2
    static let tilesPerGroup = 3
    static let groups = 2

    /// The star: one glint every 8 s, 2.4 s up and 2.9 s down, the rest
    /// still. It swells by 32% and turns 16°; its halo opens from 0.45 to
    /// 1 to 1.3 and fades from 0.9 to nothing.
    static let starCycle: TimeInterval = 8
    static let starRise: TimeInterval = 2.4
    static let starFall: TimeInterval = 2.9
    static let starGrowth = 0.32
    static let starTurn = 16.0
    static let haloStartScale = 0.45
    static let haloEndScale = 1.3
    static let haloPeakOpacity = 0.9

    /// The thin orbit: every 17 s it moves for 7.5 s, leaning about 3° one
    /// way and 3° the other and opening by a tenth. 17 s is out of step
    /// with the tiles and the star on purpose, so it isn't paced. It first
    /// moves 6 s in.
    static let orbitCycle: TimeInterval = 17
    static let orbitMove: TimeInterval = 7.5
    static let orbitDelay: TimeInterval = 11
    static let orbitLean = 3.0
    static let orbitOpening = 0.1

    /// The whole mark: 11 points up, then back, 7 s each way.
    static let floatSwing: TimeInterval = 7
    static let floatDistance = 11.0

    // MARK: - The globe

    /// The meridians' angle: θ0 at time 0, one turn every 24 s.
    var turnAngle: Double {
        Self.startAngle + 2 * .pi * time / Self.turn
    }

    /// The first meridian, then the second a quarter turn on: thinner and
    /// fainter. Still, only the icon's own.
    var meridians: [Meridian] {
        guard !isStill else {
            return [Meridian(rx: Double(AtlasMarkGeometry.meridianRadii.width), opacity: 1, width: AtlasMarkGeometry.meridianWidth)]
        }
        let first = Self.meridian(at: turnAngle)
        let second = Self.meridian(at: turnAngle + .pi / 2)
        return [
            Meridian(rx: first.rx, opacity: first.opacity, width: AtlasMarkGeometry.meridianWidth),
            Meridian(
                rx: second.rx,
                opacity: second.opacity * Double(AtlasMarkGeometry.Welcome.secondMeridianOpacity),
                width: AtlasMarkGeometry.Welcome.secondMeridianWidth
            ),
        ]
    }

    /// A meridian at angle `theta` (radians): 300·|sin θ| wide, fading out
    /// as it nears the rim.
    static func meridian(at theta: Double) -> (rx: Double, opacity: Double) {
        let reach = abs(sin(theta))
        return (Double(AtlasMarkGeometry.globeRadius) * reach, min(1, meridianFade * (1 - reach)))
    }

    // MARK: - The tiles

    /// Each tile's place in seconds along a lap, from its group's middle
    /// tile: the first tile leads by 1.2 s, the last trails by 1.2 s, and
    /// the second group is half a lap on.
    static var tileOffsets: [TimeInterval] {
        (0..<groups).flatMap { group in
            (0..<tilesPerGroup).map { tile in
                Double(group) * lap / Double(groups) + Double(tilesPerGroup / 2 - tile) * tileSpacing
            }
        }
    }

    /// The six tiles. A group's middle tile is at the band's right end, below
    /// the star, when the star is at its brightest (2.4 s into each glint),
    /// at either pace: at pace 2 every other arrival falls on a glint.
    var tiles: [Tile] {
        guard !isStill else { return [] }
        let band = AtlasMarkGeometry.band
        return Self.tileOffsets.map { offset in
            let along = pace * (time - Self.starRise) + Self.lap / 2 + offset
            let phase = 2 * Double.pi * along / Self.lap
            return Tile(x: -band.rx * cos(phase), y: band.ry * sin(phase), widthScale: sin(phase), isFront: sin(phase) >= 0)
        }
    }

    // MARK: - The star

    var star: Star {
        guard !isStill else { return .rest }
        let position = Self.positive(time.truncatingRemainder(dividingBy: Self.starCycle), cycle: Self.starCycle)
        if position < Self.starRise {
            let progress = Self.starEase.value(at: position / Self.starRise)
            return Star(
                scale: 1 + Self.starGrowth * progress,
                rotation: Self.starTurn * progress,
                haloScale: Self.haloStartScale + (1 - Self.haloStartScale) * progress,
                haloOpacity: Self.haloPeakOpacity * progress
            )
        }
        if position < Self.starRise + Self.starFall {
            let progress = Self.starEase.value(at: (position - Self.starRise) / Self.starFall)
            return Star(
                scale: 1 + Self.starGrowth * (1 - progress),
                rotation: Self.starTurn * (1 - progress),
                haloScale: 1 + (Self.haloEndScale - 1) * progress,
                haloOpacity: Self.haloPeakOpacity * (1 - progress)
            )
        }
        return .rest
    }

    // MARK: - The thin orbit

    /// About 3° one way, back through centre to 3° the other, and settled,
    /// opening by a tenth while it moves: one motion that starts and ends
    /// at zero speed.
    var orbit: Orbit {
        guard !isStill else { return .rest }
        let position = Self.positive((time + Self.orbitDelay).truncatingRemainder(dividingBy: Self.orbitCycle), cycle: Self.orbitCycle)
        guard position < Self.orbitMove else { return .rest }
        let unit = position / Self.orbitMove
        let swell = pow(sin(.pi * unit), 2)
        return Orbit(lean: Self.leanAmplitude * sin(2 * .pi * unit) * swell, openness: 1 + Self.orbitOpening * swell)
    }

    /// sin(2πu)·sin²(πu) peaks at u = 1/3 at about 0.65: scaled so the peak
    /// is `orbitLean`.
    private static let leanAmplitude = orbitLean / (sin(2 * .pi / 3) * pow(sin(.pi / 3), 2))

    // MARK: - The float

    /// Points, negative up: 0 at time 0, 11 up at 7 s, back at 14 s.
    var floatOffset: Double {
        guard !isStill else { return 0 }
        let position = Self.positive(time.truncatingRemainder(dividingBy: 2 * Self.floatSwing), cycle: 2 * Self.floatSwing)
        let way = position < Self.floatSwing ? position / Self.floatSwing : 2 - position / Self.floatSwing
        return -Self.floatDistance * Self.floatEase.value(at: way)
    }

    // MARK: - Curves

    /// The star's CSS `cubic-bezier(.45, 0, .25, 1)`, on each way.
    private static let starEase = UnitBezier(x1: 0.45, y1: 0, x2: 0.25, y2: 1)
    /// CSS `ease-in-out`.
    private static let floatEase = UnitBezier(x1: 0.42, y1: 0, x2: 0.58, y2: 1)

    private static func positive(_ remainder: Double, cycle: Double) -> Double {
        remainder < 0 ? remainder + cycle : remainder
    }
}
