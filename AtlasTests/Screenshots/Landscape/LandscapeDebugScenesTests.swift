//
//  LandscapeDebugScenesTests.swift
//  Atlas
//

#if DEBUG
import Testing
@testable import Atlas

/// Board 119's scenes resolve, the design's names included.
@MainActor
@Suite("LandscapeDebugScenes")
struct LandscapeDebugScenesTests {
    @Test(arguments: LandscapeDebugScenes.ids)
    func everySceneHasAView(id: String) {
        #expect(LandscapeDebugScenes.view(for: id) != nil)
        #expect(DebugScene.requestedID(in: ["Atlas", "-AtlasDebugScene", id]) == id)
    }

    @Test func theDesignsNamesOpenThem() {
        #expect(DesignSceneAliases.aliases["ic-vgl"] == "gl-vision")
        for id in ["gl-mac", "gl-sel", "lk-mac", "lk-bold", "lk-cine", "wm-one"] {
            #expect(LandscapeDebugScenes.ids.contains(id))
        }
        #expect(LandscapeDebugScenes.view(for: "sets") == nil)
    }
}
#endif
