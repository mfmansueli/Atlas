//
//  WatchSizeDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Board 118's scenes open a view each, and their example data reaches the
/// states it draws.
@MainActor
@Suite("WatchSizeDebugScenes")
struct WatchSizeDebugScenesTests {
    @Test(arguments: WatchSizeDebugScenes.ids)
    func everySceneHasAView(id: String) {
        #expect(WatchSizeDebugScenes.view(for: id) != nil)
    }

    @Test func idsAreUnique() {
        #expect(Set(WatchSizeDebugScenes.ids).count == WatchSizeDebugScenes.ids.count)
        #expect(WatchSizeDebugScenes.view(for: "sets") == nil)
    }

    private func plan(_ data: WatchSizeDebugData, state: ScreenshotPushState = ScreenshotPushState()) -> ScreenshotPushPlan {
        ScreenshotPushPlanner().plan(ScreenshotPushTestFixtures.input(document: data.document, live: data.live, state: state))
    }

    @Test func theNewSizeAddsFifteenAndTakesOffFifteen() throws {
        let plan = plan(WatchSizeDebugData(isPushed: false))
        let swap = try #require(plan.sizeSwap)
        #expect(swap.adding?.count == 15)
        #expect(swap.leaving.map(\.count) == [15])
        #expect(plan.countedItems.count == 15)
    }

    @Test func goingBackBringsFifteen() throws {
        let data = WatchSizeDebugData(isPushed: true)
        #expect(plan(data).items.isEmpty, "Nothing waits after the push")
        let swap = try #require(plan(data, state: data.restoring).sizeSwap)
        #expect(swap.isRestore)
        #expect(swap.adding?.count == 15)
        #expect(swap.leaving.map(\.count) == [15])
    }

    @Test func threeChangesWouldBeLost() {
        var data = WatchSizeDebugData(isPushed: true)
        data.change()
        #expect(plan(data).countedItems.count == 3)
    }
}
#endif
