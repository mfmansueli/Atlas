//
//  WelcomeMotionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The welcome header's motion table (26 Nov).
@Suite("WelcomeMotion")
struct WelcomeMotionTests {
    private static let accuracy = 1e-6

    // MARK: Still frame

    @Test func timeZeroIsTheIcon() {
        let motion = WelcomeMotion(time: 0)
        #expect(abs(WelcomeMotion.startAngle * 180 / .pi - 25.3) < 0.05)
        #expect(abs(motion.meridians[0].rx - 128) < Self.accuracy)
        #expect(motion.meridians[0].opacity == 1)
        #expect(motion.meridians[0].width == AtlasMarkGeometry.meridianWidth)
        #expect(motion.star.scale == 1)
        #expect(motion.star.rotation == 0)
        #expect(motion.star.haloOpacity == 0)
        #expect(motion.orbit == .rest)
        #expect(motion.floatOffset == 0)
    }

    @Test(arguments: [0.0, 3.1, 7, 9.4, 40.2])
    func reduceMotionIsTheStillIconAtAnyTime(time: Double) {
        let motion = WelcomeMotion(time: time, pace: 2, isStill: true)
        #expect(motion.meridians.count == 1)
        #expect(abs(motion.meridians[0].rx - 128) < Self.accuracy)
        #expect(motion.meridians[0].opacity == 1)
        #expect(motion.tiles.isEmpty)
        #expect(motion.star == .rest)
        #expect(motion.orbit == .rest)
        #expect(motion.floatOffset == 0)
    }

    // MARK: Globe

    @Test(arguments: [0.0, 1.5, 4, 6, 9.9, 13, 21.7])
    func meridiansFollowTheirFormula(time: Double) {
        let meridians = WelcomeMotion(time: time).meridians
        #expect(meridians.count == 2)
        let theta = WelcomeMotion.startAngle + 2 * .pi * time / 24
        let first = abs(sin(theta)), second = abs(sin(theta + .pi / 2))
        #expect(abs(meridians[0].rx - 300 * first) < Self.accuracy)
        #expect(abs(meridians[0].opacity - min(1, 2.4 * (1 - first))) < Self.accuracy)
        #expect(abs(meridians[1].rx - 300 * second) < Self.accuracy)
        #expect(abs(meridians[1].opacity - 0.45 * min(1, 2.4 * (1 - second))) < Self.accuracy)
        #expect(meridians[0].width == 22)
        #expect(meridians[1].width == 16)
    }

    @Test func theGlobeTurnsOnceIn24Seconds() {
        for time in stride(from: 0.0, to: 24, by: 1.3) {
            let now = WelcomeMotion(time: time).meridians
            let later = WelcomeMotion(time: time + 24).meridians
            for index in now.indices {
                #expect(abs(now[index].rx - later[index].rx) < Self.accuracy)
                #expect(abs(now[index].opacity - later[index].opacity) < Self.accuracy)
            }
        }
        // A quarter turn: the first meridian is where the second was.
        #expect(abs(WelcomeMotion(time: 6).meridians[0].rx - WelcomeMotion(time: 0).meridians[1].rx) < Self.accuracy)
    }

    @Test func theTurnKeepsItsSpeedWhileReading() {
        #expect(WelcomeMotion(time: 5, pace: 2).meridians == WelcomeMotion(time: 5).meridians)
    }

    // MARK: Tiles

    @Test func sixTilesInTwoGroupsHalfALapApart() {
        let tiles = WelcomeMotion(time: 0).tiles
        #expect(tiles.count == 6)
        // The second group is where the first is, half a lap on: mirrored.
        for index in 0..<3 {
            #expect(abs(tiles[index].x + tiles[index + 3].x) < Self.accuracy)
            #expect(abs(tiles[index].y + tiles[index + 3].y) < Self.accuracy)
        }
    }

    @Test func tilesRideTheIconsBand() {
        for time in stride(from: 0.0, to: 16, by: 0.7) {
            for tile in WelcomeMotion(time: time).tiles {
                let onEllipse = pow(tile.x / 440, 2) + pow(tile.y / 130, 2)
                #expect(abs(onEllipse - 1) < 1e-9)
                // In front below the centre, a sliver at the ends.
                #expect(tile.isFront == (tile.y >= 0))
                #expect(abs(tile.widthScale - tile.y / 130) < 1e-9)
            }
        }
    }

    @Test func oneLapIn16SecondsAnd8WhileReading() {
        let start = WelcomeMotion(time: 1).tiles
        let lap = WelcomeMotion(time: 17).tiles
        let halfLap = WelcomeMotion(time: 9).tiles
        let fastStart = WelcomeMotion(time: 1, pace: 2).tiles
        let fastLap = WelcomeMotion(time: 9, pace: 2).tiles
        for index in start.indices {
            #expect(abs(start[index].x - lap[index].x) < Self.accuracy)
            #expect(abs(start[index].x + halfLap[index].x) < Self.accuracy)
            #expect(abs(fastStart[index].x - fastLap[index].x) < Self.accuracy)
            #expect(abs(fastStart[index].y - fastLap[index].y) < Self.accuracy)
        }
    }

    @Test(arguments: [1.0, 2.0])
    func aGroupReachesTheBandsRightEndAsTheStarPeaks(pace: Double) {
        let tiles = WelcomeMotion(time: 2.4, pace: pace).tiles
        // The middle tile of the first group, at the end below the star.
        #expect(abs(tiles[1].x - 440) < Self.accuracy)
        #expect(abs(tiles[1].widthScale) < Self.accuracy)
        // The first tile has gone behind; the last is still in front.
        #expect(!tiles[0].isFront)
        #expect(tiles[2].isFront)
    }

    // MARK: Star

    @Test func starGlintsEveryEightSeconds() {
        let rest = WelcomeMotion(time: 0).star
        #expect(rest.scale == 1)
        let peak = WelcomeMotion(time: 2.4).star
        #expect(abs(peak.scale - 1.32) < Self.accuracy)
        #expect(abs(peak.rotation - 16) < Self.accuracy)
        #expect(abs(peak.haloScale - 1) < Self.accuracy)
        #expect(abs(peak.haloOpacity - 0.9) < Self.accuracy)
        let rising = WelcomeMotion(time: 1.2).star
        #expect(rising.scale > 1 && rising.scale < 1.32)
        let falling = WelcomeMotion(time: 4).star
        #expect(falling.scale > 1 && falling.scale < 1.32)
        #expect(falling.haloScale > 1)
        let down = WelcomeMotion(time: 5.3).star
        #expect(abs(down.scale - 1) < Self.accuracy)
        #expect(abs(down.rotation) < Self.accuracy)
        #expect(abs(down.haloOpacity) < Self.accuracy)
        // 2.7 s still, then the next glint.
        #expect(WelcomeMotion(time: 6.5).star == .rest)
        #expect(WelcomeMotion(time: 7.99).star == .rest)
        #expect(WelcomeMotion(time: 8).star == WelcomeMotion(time: 0).star)
        #expect(abs(WelcomeMotion(time: 10.4).star.scale - 1.32) < Self.accuracy)
    }

    // MARK: Thin orbit

    @Test func orbitRestsOutsideItsSevenAndAHalfSeconds() {
        // It moves from 6 s to 13.5 s, then every 17 s.
        for time in [0.0, 3, 5.99, 13.5, 16, 22.99] {
            #expect(WelcomeMotion(time: time).orbit == .rest)
        }
        #expect(WelcomeMotion(time: 9).orbit != .rest)
        #expect(WelcomeMotion(time: 26).orbit != .rest)
    }

    @Test func orbitLeansThreeDegreesEachWayAndOpensATenth() {
        let start = 17 - WelcomeMotion.orbitDelay
        let oneWay = WelcomeMotion(time: start + 7.5 / 3).orbit
        let otherWay = WelcomeMotion(time: start + 7.5 * 2 / 3).orbit
        #expect(abs(oneWay.lean - 3) < Self.accuracy)
        #expect(abs(otherWay.lean + 3) < Self.accuracy)
        let middle = WelcomeMotion(time: start + 3.75).orbit
        #expect(abs(middle.lean) < Self.accuracy)
        #expect(abs(middle.openness - 1.1) < Self.accuracy)
        for time in stride(from: start, to: start + 7.5, by: 0.1) {
            #expect(abs(WelcomeMotion(time: time).orbit.lean) <= 3 + Self.accuracy)
        }
    }

    @Test func orbitStartsAndEndsAtZeroSpeed() {
        let start = 17 - WelcomeMotion.orbitDelay
        let step = 0.001
        for edge in [start, start + 7.5 - step] {
            let here = WelcomeMotion(time: edge).orbit, next = WelcomeMotion(time: edge + step).orbit
            #expect(abs(next.lean - here.lean) / step < 0.01)
            #expect(abs(next.openness - here.openness) / step < 0.01)
        }
    }

    @Test func orbitKeepsItsOwnPaceWhileReading() {
        #expect(WelcomeMotion(time: 9, pace: 2).orbit == WelcomeMotion(time: 9).orbit)
    }

    // MARK: Float

    @Test func markFloatsElevenPointsSevenSecondsEachWay() {
        #expect(WelcomeMotion(time: 0).floatOffset == 0)
        #expect(abs(WelcomeMotion(time: 7).floatOffset + 11) < Self.accuracy)
        #expect(abs(WelcomeMotion(time: 14).floatOffset) < Self.accuracy)
        #expect(abs(WelcomeMotion(time: 3.5).floatOffset + 5.5) < Self.accuracy)
        #expect(abs(WelcomeMotion(time: 21).floatOffset + 11) < Self.accuracy)
        // Ease in-out: slow at either end.
        #expect(abs(WelcomeMotion(time: 0.1).floatOffset) < 0.05)
        #expect(abs(WelcomeMotion(time: 6.9).floatOffset + 11) < 0.05)
    }
}
