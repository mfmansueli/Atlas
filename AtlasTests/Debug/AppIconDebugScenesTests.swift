//
//  AppIconDebugScenesTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// `icon-final`: the drawn icon beside the built one.
@MainActor
@Suite("App icon · DEBUG scenes")
struct AppIconDebugScenesTests {
    @Test func iconFinalIsListedAndOpens() {
        #expect(AppIconDebugScenes.ids == ["icon-final"])
        #expect(AppIconDebugScenes.view(for: "icon-final") != nil)
        #expect(AppIconDebugScenes.view(for: "mb-glyphs") == nil)
    }

    @Test func theLaunchArgumentReachesIt() {
        #expect(DebugScene.requestedID(in: ["Atlas", DebugScene.launchArgument, "icon-final"]) == "icon-final")
    }
}
