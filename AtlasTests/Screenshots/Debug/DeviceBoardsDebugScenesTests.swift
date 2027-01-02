//
//  DeviceBoardsDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// The scenes of boards 115 and 117 resolve, and each id is its own.
@MainActor
@Suite("Boards 115 and 117 scenes")
struct DeviceBoardsDebugScenesTests {
    @Test(arguments: HomeDeviceDebugScenes.ids)
    func everyHomeSceneHasAView(id: String) {
        #expect(HomeDeviceDebugScenes.view(for: id) != nil)
        #expect(DebugScene.requestedID(in: ["Atlas", "-AtlasDebugScene", id]) == id)
    }

    @Test(arguments: DeviceCaptureDebugScenes.ids)
    func everyCaptureSceneHasAView(id: String) {
        #expect(DeviceCaptureDebugScenes.view(for: id) != nil)
        #expect(DebugScene.requestedID(in: ["Atlas", "-AtlasDebugScene", id]) == id)
    }

    @Test func otherIDsAreLeftAlone() {
        #expect(HomeDeviceDebugScenes.view(for: "ic-w") == nil)
        #expect(DeviceCaptureDebugScenes.view(for: "ho-mac") == nil)
    }

    /// Opaque, in the size they say: what a simulator saves.
    @Test func theScenesFilesAreWhatTheySay() {
        let watch = DeviceCaptureDebugFiles.watch("focus.png", slot: 0)
        #expect(DeviceCaptureProblem(watch, on: .watch) == nil)
        let vision = DeviceCaptureDebugFiles.vision("low-tide.png", slot: 0)
        #expect(DeviceCaptureProblem(vision, on: .visionPro) == nil)
    }
}
#endif
