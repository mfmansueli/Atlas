//
//  GrowPlanNextUpSourceTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Board 99: an accepted Grow plan step joins the menu bar’s Next up at its
/// own impact; suggested, dismissed and done steps don't.
@Suite("Next up · Grow plan steps")
struct GrowPlanNextUpSourceTests {
    private let now = Date(timeIntervalSince1970: 1_795_962_720)
    private var context: NextUpContext { NextUpContext(appID: "app", appName: "Alba", primaryLocale: "en-US", now: now) }

    private func step(_ id: String, impact: GrowPlanImpact, area: GrowPlanArea, decision: GrowPlanDecision) -> GrowPlanStep {
        GrowPlanStep(
            id: id, order: 1, title: "Show the free week in onboarding", why: "0 of 24 downloads started a trial.",
            expected: "More trials from the same downloads", impact: impact, area: area, decision: decision
        )
    }

    @Test func onlyAcceptedStepsJoinAtTheirImpact() throws {
        let source = GrowPlanNextUpSource(
            steps: [
                step("a", impact: .revenue, area: .pricing, decision: .accepted),
                step("b", impact: .reach, area: .storePage, decision: .suggested),
                step("c", impact: .polish, area: .storePage, decision: .dismissed),
                step("d", impact: .polish, area: .storePage, decision: .done),
            ],
            planDate: now
        )
        let entries = source.entries(in: context)
        let entry = try #require(entries.first)
        #expect(entries.map(\.id) == ["growPlan.a"])
        #expect(entry.impact == .revenue)
        #expect(entry.row.tone == .ai)
        #expect(entry.row.action == .effect(.open(.subscriptionPricing, nil)))
    }

    @Test func aStepForTheAppsCodeOpensThePlan() throws {
        let source = GrowPlanNextUpSource(steps: [step("a", impact: .blocksReview, area: .app, decision: .accepted)], planDate: now)
        let entry = try #require(source.entries(in: context).first)
        #expect(entry.impact == .blocksAppReview)
        #expect(entry.menuDetail == "From your plan")
        #expect(entry.row.action == .effect(.open(.overview, nil)))
    }
}
