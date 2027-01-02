//
//  CountBadgeToneTests.swift
//  AtlasTests
//

import SwiftUI
import Testing
@testable import Atlas

/// A count on an accent-filled row (README-DS §20): grey turns white, since
/// it can't be read on blue; purple, amber and blue keep what they mean.
@Suite("Count badge on a selected row")
struct CountBadgeToneTests {
    @Test func greyTurnsWhite() {
        #expect(CountBadgeTone.neutral.foreground(onSelection: true) == .white)
        #expect(CountBadgeTone.neutral.background(onSelection: true) != CountBadgeTone.neutral.background())
        #expect(CountBadgeTone.neutral.foreground() == Palette.label)
    }

    @Test(arguments: [CountBadgeTone.suggestions, .blocker, .changes])
    func theOthersStay(tone: CountBadgeTone) {
        #expect(tone.foreground(onSelection: true) == tone.foreground())
        #expect(tone.background(onSelection: true) == tone.background())
    }
}
