//
//  MenuBarMenuLayoutTests.swift
//  AtlasTests
//

import AppKit
import Testing
@testable import Atlas

/// The menu bar's menu never outgrows the screen: the status and the
/// commands keep their height, and the list takes what's left.
@MainActor
@Suite("Menu bar menu · fits the screen")
struct MenuBarMenuLayoutTests {
    @Test func withRoomEveryPartKeepsItsHeight() {
        #expect(MenuBarMenuLayout.heights(ideal: [60, 300, 220], scrolling: 1, maxHeight: 900) == [60, 300, 220])
        #expect(MenuBarMenuLayout.heights(ideal: [60, 300, 220], scrolling: 1, maxHeight: 580) == [60, 300, 220])
    }

    @Test func aShortScreenShortensOnlyTheList() {
        #expect(MenuBarMenuLayout.heights(ideal: [60, 900, 220], scrolling: 1, maxHeight: 700) == [60, 420, 220])
    }

    @Test func theListNeverGoesBelowNothing() {
        #expect(MenuBarMenuLayout.heights(ideal: [60, 900, 220], scrolling: 1, maxHeight: 200) == [60, 0, 220])
    }

    @Test func withoutAListNothingGivesWay() {
        #expect(MenuBarMenuLayout.heights(ideal: [60, 220], scrolling: nil, maxHeight: 100) == [60, 220])
    }

    /// 4 between the icon and the menu, 8 under it.
    @Test func theRoomIsWhatsUnderTheIcon() {
        let icon = NSRect(x: 1200, y: 875, width: 24, height: 24)
        #expect(MenuBarPanel.room(below: icon, in: NSRect(x: 0, y: 70, width: 1440, height: 805)) == 793)
        #expect(MenuBarPanel.room(below: icon, in: NSRect(x: 0, y: 900, width: 1440, height: 10)) == 0)
    }
}
