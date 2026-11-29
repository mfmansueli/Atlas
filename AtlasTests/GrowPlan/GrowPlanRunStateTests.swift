//
//  GrowPlanRunStateTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// What the grow plan card shows (board 99): nothing, the run counted in
/// its four units (from the Atlas tools it called, never from time), the
/// run that stopped early (amber), or the plan.
@Suite("Grow plan · run state")
struct GrowPlanRunStateTests {
    private let start = LoopDebugData.createdAt

    private func run(_ phase: ClaudeCodeRun.Phase, tools: [String] = [], startedAt: Date? = nil) -> ClaudeCodeRun {
        var run = ClaudeCodeRun(
            id: UUID(), appID: LoopDebugData.appID, appName: "Lumen Journal", purpose: .growPlan, prompt: "Plan",
            workingDirectory: "/Users/sam/Developer/Lumen", startedAt: startedAt ?? start.addingTimeInterval(60)
        )
        run.phase = phase
        run.activity = tools.enumerated().map { ClaudeCodeActivity(id: $0.offset, date: start, kind: .atlas, text: $0.element) }
        return run
    }

    @Test func noPlanAndNoRunIsEmpty() {
        #expect(GrowPlanRunState.make(plan: nil, run: nil, appName: "Lumen") == .empty)
    }

    @Test func aWorkingRunCountsTheUnitsItReached() {
        let state = GrowPlanRunState.make(plan: nil, run: run(.working, tools: ["get_overview", "get_analytics_funnel"]), appName: "Lumen")
        #expect(state == .running(GrowPlanRunProgress(current: .analytics)))
        #expect(GrowPlanRunProgress(current: .analytics).progress.label == "2 of 4")
    }

    @Test func progressNeverGoesBack() {
        let progress = GrowPlanRunProgress.make(activity: [
            ClaudeCodeActivity(id: 1, date: start, kind: .atlas, text: "get_analytics_changes"),
            ClaudeCodeActivity(id: 2, date: start, kind: .atlas, text: "get_overview"),
            ClaudeCodeActivity(id: 3, date: start, kind: .file, text: "Read README.md"),
        ])
        #expect(progress.current == .changes)
        #expect(progress.units.map(\.state) == [.done, .done, .now, .later])
    }

    @Test func unitsComeFromAtlasToolsOnly() {
        #expect(GrowPlanRunProgress.unit(forTool: "propose_plan") == .writing)
        #expect(GrowPlanRunProgress.unit(forTool: "get_analytics_breakdown") == .analytics)
        #expect(GrowPlanRunProgress.unit(forTool: "get_prices") == .changes)
        #expect(GrowPlanRunProgress.unit(forTool: "suggest_fields") == nil)
    }

    @Test func aFailedRunSaysWhyInAmberWords() {
        let state = GrowPlanRunState.make(plan: nil, run: run(.failed(.claudeError("Overloaded"))), appName: "Lumen")
        guard case let .failed(failure) = state else {
            Issue.record("expected failed, got \(state)")
            return
        }
        #expect(failure.reason.hasSuffix("nothing changed in Lumen."))
        #expect(GrowPlanRunFailure.title == "The plan stopped before it was ready.")
    }

    @Test func aRunThatEndedWithoutAPlanFailed() {
        let state = GrowPlanRunState.make(plan: nil, run: run(.finished), appName: "Lumen")
        #expect(state == .failed(.noPlan(client: "Claude Code", appName: "Lumen")))
    }

    @Test func thePlanWinsOverTheRunThatMadeIt() {
        var plan = LoopDebugData.plan()
        plan.createdAt = start.addingTimeInterval(120)
        // The run started before the plan arrived: it made it.
        #expect(GrowPlanRunState.make(plan: plan, run: run(.finished), appName: "Lumen") == .arrived)
        // A newer run takes the card while it works.
        let newer = run(.working, startedAt: start.addingTimeInterval(600))
        #expect(GrowPlanRunState.make(plan: plan, run: newer, appName: "Lumen").isRunning)
        // Stopped by the person: the plan before stays.
        #expect(GrowPlanRunState.make(plan: plan, run: run(.stopped, startedAt: start.addingTimeInterval(600)), appName: "Lumen") == .arrived)
    }

    @Test func aDismissedPlanLeavesTheCardEmpty() {
        var plan = LoopDebugData.plan()
        plan.isDismissed = true
        #expect(GrowPlanRunState.make(plan: plan, run: nil, appName: "Lumen") == .empty)
    }
}
#endif
