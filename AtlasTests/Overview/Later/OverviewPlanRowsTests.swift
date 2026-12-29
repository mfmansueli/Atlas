//
//  OverviewPlanRowsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: a plan's steps are rows with their number, a clock while
/// Xcode has them, and a checkmark once they're done.
@Suite("Overview · the plan’s rows")
struct OverviewPlanRowsTests {
    private typealias Support = OverviewTestSupport

    @Test func stepsAreNumberedInThePlansOrder() {
        let steps = [
            Support.step(3, "Third"), Support.step(1, "First", decision: .dismissed), Support.step(2, "Second"),
            Support.step(4, "Stops the review", impact: .blocksReview),
        ]
        let rows = OverviewPlanRows(plan: Support.plan(steps)).rows
        #expect(rows.map(\.title) == ["Second", "Third"], "what blocks App Review is in the version card")
        #expect(rows.map(\.lead) == [.number(1), .number(2)])
        #expect(rows.allSatisfy { $0.tone == .ai && $0.detail?.canPutOff == true })
        #expect(rows.first?.line == "Why 2")
        #expect(rows.first?.detail?.actionTitle == "Open Store Page")
        #expect(rows.first?.detail?.action == .planStep("s2", .open))
        #expect(rows.first?.detail?.source?.text == "Suggested by Claude Code")
    }

    @Test func aStepInTheAppsCodeStartsTheAssistant() throws {
        let plan = Support.plan([Support.step(1, "Show the free week", area: .app)])
        let detail = try #require(OverviewPlanRows(plan: plan).rows.first?.detail)
        #expect(detail.actionTitle == "Change the App…")
        #expect(detail.action == .planStep("s1", .changeApp))
        #expect(detail.startsAssistant)
    }

    @Test func theSubtitleCountsWhatsDone() {
        let steps = [Support.step(1, "One", decision: .done), Support.step(2, "Two"), Support.step(3, "Three")]
        #expect(OverviewPlanRows(plan: Support.plan(steps)).subtitle.hasPrefix("1 of 3 done · Atlas checks how it went on "))
        #expect(OverviewPlanRows(plan: Support.plan([steps[1]])).subtitle.hasPrefix("1 step · "))
        #expect(OverviewPlanRows(plan: Support.plan([steps[1], steps[2]])).subtitle.hasPrefix("2 steps, most useful first · "))
    }

    @Test func aDoneStepIsAGreenLineWithNothingToOpen() {
        let row = OverviewPlanRows(plan: Support.plan([Support.step(1, "One", decision: .done)])).rows.first
        #expect(row?.tone == .ok)
        #expect(row?.isStatic == true)
        #expect(row?.line == "Done · Atlas is checking how it goes")
    }

    @Test func aStepWaitingInReviewAndPushOpensIt() {
        let plan = Support.plan([Support.step(1, "One", decision: .accepted)])
        let row = OverviewPlanRows(plan: plan, follows: ["s1": .notPushed]).rows.first
        #expect(row?.line == "Waiting in Review & Push")
        #expect(row?.detail?.action == .effect(.reviewPush))
        #expect(row?.detail?.canPutOff == false)
    }
}
