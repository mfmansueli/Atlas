//
//  WelcomeHeaderTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

@Suite("WelcomeHeader")
struct WelcomeHeaderTests {
    @Test func reduceMotionFromEitherSourceMakesItStill() {
        #expect(!WelcomeHeader.isStill(reduceMotion: false, systemReducesMotion: false, forcesStill: false))
        #expect(WelcomeHeader.isStill(reduceMotion: true, systemReducesMotion: false, forcesStill: false))
        #expect(WelcomeHeader.isStill(reduceMotion: false, systemReducesMotion: true, forcesStill: false))
        #expect(WelcomeHeader.isStill(reduceMotion: false, systemReducesMotion: false, forcesStill: true))
    }

    @Test func theClockStopsWhenStillOrUnseen() {
        #expect(!WelcomeHeader.isPaused(isStill: false, isWindowVisible: true))
        #expect(WelcomeHeader.isPaused(isStill: true, isWindowVisible: true))
        #expect(WelcomeHeader.isPaused(isStill: false, isWindowVisible: false))
    }
}
