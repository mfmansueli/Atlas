//
//  MenuBarWorkingLoopTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("MenuBarWorkingLoop")
struct MenuBarWorkingLoopTests {
    private typealias Loop = AtlasMarkGeometry.MenuBar.Loop

    @Test func oneLapIs84FramesIn2_8Seconds() {
        #expect(MenuBarWorkingLoop.frameCount == 84)
        #expect(Loop.period == 2.8)
        #expect(MenuBarWorkingLoop.time(ofFrame: 0) == 0)
        #expect(MenuBarWorkingLoop.time(ofFrame: 84) == 0)
        #expect(MenuBarWorkingLoop.time(ofFrame: -1) == 83.0 / 84)
    }

    @Test func positionRunsAHundredALapFasterInFront() {
        #expect(abs(MenuBarWorkingLoop.amplitude - 5.093) < 0.001)
        #expect(abs(MenuBarWorkingLoop.position(at: 0)) < 1e-9)
        #expect(abs(MenuBarWorkingLoop.position(at: 1) - 100) < 1e-9)
        // Always forward.
        var previous = MenuBarWorkingLoop.position(at: 0)
        for step in 1...200 {
            let next = MenuBarWorkingLoop.position(at: Double(step) / 200)
            #expect(next > previous)
            previous = next
        }
        // Faster in front (the first half of the lap) than behind.
        #expect(MenuBarWorkingLoop.position(at: 0.5) > 50)
    }

    @Test func dashOffsetsMatchTheBoard() {
        let head = Loop.segments[0], middle = Loop.segments[1]
        #expect(abs(MenuBarWorkingLoop.frontOffset(head, at: 0) - 7) < 1e-9)
        // The still frame, t = 0.2, as the board draws it.
        #expect(abs(MenuBarWorkingLoop.frontOffset(head, at: 0.2) + 16.52) < 0.01)
        #expect(abs(MenuBarWorkingLoop.backOffset(head, at: 0.2) - 33.48) < 0.01)
        #expect(abs(MenuBarWorkingLoop.frontOffset(middle, at: 0.2) + 9.52) < 0.01)
        #expect(abs(MenuBarWorkingLoop.backOffset(middle, at: 0.2) - 40.48) < 0.01)
    }

    @Test func offsetsAreContinuousModulo100AcrossTheLapsEnd() {
        for segment in Loop.segments {
            for offset in [MenuBarWorkingLoop.frontOffset, MenuBarWorkingLoop.backOffset] {
                let start = offset(segment, 0), end = offset(segment, 1)
                let difference = (end - start).truncatingRemainder(dividingBy: 100)
                #expect(abs(difference) < 1e-9)
                // And the dashes they draw are the same.
                #expect(MenuBarWorkingLoop.dashRanges(offset: start).count == MenuBarWorkingLoop.dashRanges(offset: end).count)
            }
            for half in [GlobeBand.Half.front, .back] {
                let start = MenuBarWorkingLoop.ranges(segment, on: half, at: 0)
                let end = MenuBarWorkingLoop.ranges(segment, on: half, at: 1)
                #expect(start.count == end.count)
                for (first, last) in zip(start, end) {
                    #expect(abs(first.lowerBound - last.lowerBound) < 1e-9)
                    #expect(abs(first.upperBound - last.upperBound) < 1e-9)
                }
            }
        }
    }

    @Test func rangesAreWhereTheDashOffsetsPutThem() {
        for step in 0..<84 {
            let time = Double(step) / 84
            for segment in Loop.segments {
                let front = MenuBarWorkingLoop.dashRanges(offset: MenuBarWorkingLoop.frontOffset(segment, at: time))
                let back = MenuBarWorkingLoop.dashRanges(offset: MenuBarWorkingLoop.backOffset(segment, at: time))
                #expect(Self.same(MenuBarWorkingLoop.ranges(segment, on: .front, at: time), front.map { ($0.lowerBound / 50)...($0.upperBound / 50) }))
                #expect(Self.same(MenuBarWorkingLoop.ranges(segment, on: .back, at: time), back.map { ($0.lowerBound / 50)...($0.upperBound / 50) }))
            }
        }
    }

    private static func same(_ first: [ClosedRange<Double>], _ second: [ClosedRange<Double>]) -> Bool {
        first.count == second.count && zip(first, second).allSatisfy {
            abs($0.lowerBound - $1.lowerBound) < 1e-9 && abs($0.upperBound - $1.upperBound) < 1e-9
        }
    }

    @Test func atTwoTenthsTheHeadIsInFront() {
        let head = Loop.segments[0]
        let front = MenuBarWorkingLoop.ranges(head, on: .front, at: 0.2)
        #expect(front.count == 1)
        #expect(abs((front.first?.lowerBound ?? 0) - 16.52 / 50) < 0.001)
        #expect(abs((front.first?.upperBound ?? 0) - 23.52 / 50) < 0.001)
        #expect(MenuBarWorkingLoop.ranges(head, on: .back, at: 0.2).isEmpty)
    }

    @Test func theStretchEntersAndLeavesAtTheLeftEnd() {
        let tail = Loop.segments[2], head = Loop.segments[0]
        // At the start the tail would be behind the globe: entering, it
        // isn't there yet.
        #expect(!MenuBarWorkingLoop.ranges(tail, on: .back, at: 0).isEmpty)
        #expect(MenuBarWorkingLoop.ranges(tail, on: .back, at: 0, clip: .enteredOnly).isEmpty)
        #expect(!MenuBarWorkingLoop.hasEntered(at: 0.05))
        #expect(MenuBarWorkingLoop.hasEntered(at: 0.25))
        // Leaving, the head (already past the left end) is gone and the
        // tail still shows behind.
        #expect(MenuBarWorkingLoop.ranges(head, on: .front, at: 0.06, clip: .leavingOnly).isEmpty)
        #expect(!MenuBarWorkingLoop.ranges(tail, on: .back, at: 0.06, clip: .leavingOnly).isEmpty)
    }

    @Test func theStarGlintsAsTheHeadReachesTheRightEnd() {
        let glint = MenuBarWorkingLoop.glintTime
        #expect(abs(glint - 0.407) < 0.001)
        #expect(abs(MenuBarWorkingLoop.position(at: glint) - 50) < 1e-6)
        let peak = MenuBarWorkingLoop.glint(at: glint + 0.015)
        #expect(abs(peak.scale - 1.42) < 1e-6)
        #expect(abs(peak.rotation - 18) < 1e-6)
        let settle = MenuBarWorkingLoop.glint(at: glint + 0.09)
        #expect(abs(settle.scale - 1.12) < 1e-6)
        #expect(abs(settle.rotation - 8) < 1e-6)
        // At rest outside the glint.
        for time in [0, 0.2, glint - 0.07, glint + 0.2, 0.9] {
            let rest = MenuBarWorkingLoop.glint(at: time)
            #expect(abs(rest.scale - 1) < 1e-6)
            #expect(abs(rest.rotation) < 1e-6)
        }
        // Growing on the way up.
        #expect(MenuBarWorkingLoop.glint(at: glint).scale > 1)
    }
}
