//
//  MenuBarGlyphPlayerTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@MainActor
@Suite("MenuBarGlyphPlayer")
struct MenuBarGlyphPlayerTests {
    private typealias Mark = AtlasMarkGeometry.MenuBar

    @Test func workingWinsOverNeedsYouAndTheDotComesBackWhenWorkEnds() {
        #expect(MenuBarIconState.resolve(isWorking: true, isPaused: false, hasConnectionProblem: false, needsCount: 3) == .working)
        #expect(MenuBarIconState.resolve(isWorking: false, isPaused: false, hasConnectionProblem: false, needsCount: 3) == .needsYou)
        #expect(MenuBarIconState.resolve(isWorking: false, isPaused: false, hasConnectionProblem: false, needsCount: 0) == .idle)

        var player = MenuBarGlyphPlayer(state: .needsYou)
        player.show(.working, animated: true, at: 0)
        #expect(player.frame(at: 1).state == .working)
        // Work ends at 1 s with something waiting: the lap finishes at 2.8,
        // the glyph brightens until 3.08, then the dot comes.
        player.show(.needsYou, animated: true, at: 1)
        #expect(player.frame(at: 2.7).state == .working)
        #expect(player.frame(at: 3.0).state == .working)
        let first = player.frame(at: 3.1)
        #expect(first.state == .needsYou)
        #expect(first.dotScale == 0)
        #expect(player.frame(at: 3.09 + MenuBarGlyphPlayer.dotMoveDuration) == .still(.needsYou))
        #expect(!player.isMoving)
    }

    @Test func workStartsDimmingWhileTheStretchEnters() {
        var player = MenuBarGlyphPlayer()
        player.show(.working, animated: true, at: 10)
        #expect(player.isMoving)
        let start = player.frame(at: 10)
        #expect(start.glyphOpacity == 1)
        #expect(start.stretch?.clip == .enteredOnly)
        #expect(start.stretch?.backBand == 0)
        #expect(player.frame(at: 10.14).glyphOpacity < 1)
        #expect(player.frame(at: 10.14).glyphOpacity > Mark.workingOpacity)
        let dim = player.frame(at: 10.3)
        #expect(dim.glyphOpacity == Mark.workingOpacity)
        // Once dim with the whole stretch in, frames are the steady loop's.
        #expect(player.frame(at: 11).loopFrame == 30)
        #expect(player.frame(at: 10 + 2.8 + 1).loopFrame == 30)
    }

    @Test func workEndsAfterTheLapThenTheGlyphBrightens() {
        var player = MenuBarGlyphPlayer()
        player.show(.working, animated: true, at: 0)
        player.show(.idle, animated: true, at: 3)
        // The second lap runs to 5.6.
        #expect(player.frame(at: 5.5).loopFrame != nil)
        let leaving = player.frame(at: 5.7)
        #expect(leaving.stretch?.clip == .leavingOnly)
        #expect(leaving.glyphOpacity > Mark.workingOpacity)
        #expect(player.isMoving)
        #expect(player.frame(at: 5.6 + 0.28) == .still(.idle))
        #expect(!player.isMoving)
    }

    @Test func workComingBackBeforeTheLapEndsKeepsTheLoopGoing() {
        var player = MenuBarGlyphPlayer()
        player.show(.working, animated: true, at: 0)
        player.show(.idle, animated: true, at: 1)
        player.show(.working, animated: true, at: 2)
        #expect(player.phase == .working(since: 0))
        #expect(player.frame(at: 3).loopFrame == 6)
    }

    @Test func needsYouPopsOnce() {
        var player = MenuBarGlyphPlayer()
        player.show(.needsYou, animated: true, at: 0)
        let shrinking = player.frame(at: 0.067)
        #expect(shrinking.starScale > 0)
        #expect(shrinking.starScale < 1)
        #expect(shrinking.starRotation > 0)
        #expect(shrinking.dotScale == 0)
        // Up to 1.22 at 55% of the dot's 0.5 s, then back to 1.
        #expect(abs(MenuBarGlyphPlayer.dotScale(at: 0.55) - 1.22) < 1e-6)
        #expect(MenuBarGlyphPlayer.dotScale(at: 0) == 0)
        #expect(MenuBarGlyphPlayer.dotScale(at: 1) == 1)
        let growing = player.frame(at: 0.3)
        #expect(growing.starScale == 0)
        #expect(growing.dotScale > 0)
        #expect(player.frame(at: 0.7) == .still(.needsYou))
        // Asked again, it stays still.
        player.show(.needsYou, animated: true, at: 1)
        #expect(!player.isMoving)
    }

    @Test func reduceMotionKeepsEverythingStill() {
        #expect(!MenuBarController.animates(preference: true, reduceMotion: true))
        #expect(!MenuBarController.animates(preference: false, reduceMotion: false))
        #expect(MenuBarController.animates(preference: true, reduceMotion: false))

        var player = MenuBarGlyphPlayer()
        player.show(.working, animated: false, at: 0)
        #expect(!player.isMoving)
        let still = player.frame(at: 5)
        #expect(still == .still(.working))
        #expect(still.stretch?.time == 0.2)
        player.show(.needsYou, animated: false, at: 6)
        #expect(!player.isMoving)
        #expect(player.frame(at: 6) == .still(.needsYou))
    }

    @Test func reduceMotionTurnedOnMidLoopStopsAtOnce() {
        var player = MenuBarGlyphPlayer()
        player.show(.working, animated: true, at: 0)
        player.show(.working, animated: false, at: 1)
        #expect(!player.isMoving)
        #expect(player.frame(at: 2) == .still(.working))
        // Turned off again, the loop carries on from the still stretch.
        player.show(.working, animated: true, at: 3)
        #expect(player.isMoving)
        #expect(player.frame(at: 3).stretch?.time == MenuBarWorkingLoop.time(ofFrame: 16))
    }

    @Test func otherStatesSwapWithoutMoving() {
        var player = MenuBarGlyphPlayer()
        for state in [MenuBarIconState.paused, .cantConnect, .idle] {
            player.show(state, animated: true, at: 0)
            #expect(!player.isMoving)
            #expect(player.frame(at: 0) == .still(state))
        }
    }
}
