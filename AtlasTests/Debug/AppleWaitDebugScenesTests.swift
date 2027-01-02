//
//  AppleWaitDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// Board 120's DEBUG scenes resolve under the canvas's ids, and the sample
/// app never has a wait of its own.
@MainActor
@Suite("DEBUG scenes · a wait for Apple")
struct AppleWaitDebugScenesTests {
    @Test(arguments: AppleWaitDebugScenes.ids)
    func sceneExists(id: String) {
        defer {
            AppleWaitDebugLaunch.explains = false
            AppleWaitDebugLaunch.refreshes = false
        }
        #expect(AppleWaitDebugScenes.view(for: id) != nil)
    }

    @Test func theCanvassAreAllThere() {
        #expect(Set(["wt-full", "wt-open", "wt-long", "wt-long0", "wt-why", "wt-ok"]).isSubset(of: Set(AppleWaitDebugScenes.ids)))
        #expect(AppleWaitDebugScenes.view(for: "wt-unknown") == nil)
    }
}
#endif
