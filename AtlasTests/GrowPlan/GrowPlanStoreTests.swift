//
//  GrowPlanStoreTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The grow plan Atlas keeps per app (board 99): deciding steps, Accept
/// and Dismiss Plan, Undo, what Next up lists, and the plan on disk.
@MainActor
@Suite("Grow plan · store")
struct GrowPlanStoreTests {
    private let appID = LoopDebugData.appID

    private func store() -> GrowPlanStore {
        let store = GrowPlanStore()
        store.set(LoopDebugData.plan())
        return store
    }

    @Test func acceptingAStepPutsItInNextUp() {
        let store = store()
        #expect(store.acceptedSteps(appID: appID).isEmpty)
        store.accept("step-3", appID: appID)
        #expect(store.acceptedSteps(appID: appID).map(\.id) == ["step-3"])
        #expect(store.step("step-3", appID: appID)?.decidedAt != nil)
        #expect(store.plan(for: appID)?.isPartlyDecided == true)
    }

    @Test func acceptPlanAcceptsOnlyWhatStillWaits() {
        let store = store()
        store.dismiss("step-4", appID: appID)
        store.acceptAll(appID: appID)
        let plan = store.plan(for: appID)
        #expect(plan?.count(.accepted) == 4)
        #expect(plan?.count(.dismissed) == 1)
        #expect(plan?.isDecided == true)
        #expect(store.acceptedSteps(appID: appID).map(\.order) == [1, 2, 3, 5])
    }

    @Test func undoBringsAStepBack() {
        let store = store()
        store.dismiss("step-2", appID: appID)
        store.undo("step-2", appID: appID)
        #expect(store.step("step-2", appID: appID)?.decision == .suggested)
        #expect(store.step("step-2", appID: appID)?.decidedAt == nil)
        store.accept("step-2", appID: appID)
        store.undo("step-2", appID: appID)
        #expect(store.acceptedSteps(appID: appID).isEmpty)
    }

    @Test func aDoneStepStaysDoneAndInNextUp() {
        let store = store()
        store.accept("step-1", appID: appID)
        store.markDone("step-1", appID: appID)
        store.undo("step-1", appID: appID)
        #expect(store.step("step-1", appID: appID)?.decision == .done)
        #expect(store.acceptedSteps(appID: appID).map(\.id) == ["step-1"])
        // A dismissed step can't be done.
        store.dismiss("step-4", appID: appID)
        store.markDone("step-4", appID: appID)
        #expect(store.step("step-4", appID: appID)?.decision == .dismissed)
    }

    @Test func dismissPlanHidesTheCardButKeepsAcceptedSteps() {
        let store = store()
        store.dismissPlan(appID: appID)
        #expect(store.plan(for: appID)?.isDismissed == true)
        #expect(store.acceptedSteps(appID: appID).isEmpty)

        let kept = self.store()
        kept.accept("step-2", appID: appID)
        kept.dismissPlan(appID: appID)
        #expect(kept.plan(for: appID)?.isDismissed == false)
        #expect(kept.acceptedSteps(appID: appID).map(\.id) == ["step-2"])
        #expect(kept.plan(for: appID)?.count(.dismissed) == 4)
    }

    @Test func everyChangeMovesTheRevision() {
        let store = store()
        let before = store.revision
        store.accept("step-3", appID: appID)
        #expect(store.revision == before + 1)
        // Nothing to accept: nothing changes.
        store.accept("step-3", appID: appID)
        #expect(store.revision == before + 1)
    }

    @Test func thePlanIsKeptOnDisk() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "GrowPlanStoreTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = GrowPlanStore(directory: directory)
        store.set(LoopDebugData.plan())
        store.accept("step-2", appID: appID)
        let reopened = GrowPlanStore(directory: directory)
        #expect(reopened.plan(for: appID)?.steps.count == 5)
        #expect(reopened.acceptedSteps(appID: appID).map(\.id) == ["step-2"])
    }

    @Test func theSummaryCountsWhatWasDecided() {
        var plan = LoopDebugData.plan(.partial)
        #expect(plan.summary.hasPrefix("2 of 5 accepted · 1 done · 1 dismissed · check on"))
        plan = LoopDebugData.plan()
        #expect(plan.summary.hasPrefix("5 steps by impact · from Claude Code,"))
        #expect(plan.accessibilityLabel == "Grow plan from Claude Code, 5 steps")
    }
}
#endif
