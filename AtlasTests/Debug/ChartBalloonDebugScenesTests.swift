//
//  ChartBalloonDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// Every chart's scene opens the one it's over and asks for a balloon.
@Suite("DEBUG scenes · charts with a balloon open", .serialized)
@MainActor
struct ChartBalloonDebugScenesTests {
    @Test(arguments: ChartBalloonDebugScenes.scenes.keys.sorted())
    func theSceneOpensItsChartsBalloon(id: String) throws {
        defer {
            ChartBalloonDebugLaunch.pending = nil
            AnalyticsDebugLaunch.pending = nil
        }
        let scene = try #require(ChartBalloonDebugScenes.scenes[id])
        #expect(ChartBalloonDebugScenes.view(for: id) != nil, "\(scene.base) is a scene")
        #expect(ChartBalloonDebugLaunch.pending == scene.opens)
    }

    @Test func otherIdsAreNotItsOwn() {
        #expect(ChartBalloonDebugScenes.view(for: "an-funnel") == nil)
        #expect(ChartBalloonDebugLaunch.pending == nil)
    }
}
#endif
