//
//  ProposePlanToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// propose_plan (board 99): up to five steps ordered by impact with one
/// check-on day; refused with every reason when a step breaks the rules;
/// a new plan keeps what the person decided about the same steps.
@MainActor
@Suite("Grow plan MCP · propose_plan")
struct ProposePlanToolTests {
    private let now = Date(timeIntervalSince1970: 1_795_867_200) // 28 Nov 2026
    private let store = GrowPlanStore()

    private var tool: ProposePlanTool {
        ProposePlanTool(store: store, now: { now })
    }

    private func call(_ arguments: [String: JSONValue]) async throws -> MCPToolOutcome {
        try await tool.call(MCPToolArguments(arguments), in: MCPToolContext(workspace: MCPTestFixtures.workspace(), clientName: "Claude Code"))
    }

    private func step(_ title: String, impact: String = "reach", area: String = "storePage", expected: String = "more page views") -> JSONValue {
        [
            "title": .string(title), "why": "2 of 40 views downloaded last month.", "expected": .string(expected),
            "impact": .string(impact), "area": .string(area),
        ]
    }

    private func arguments(_ steps: [JSONValue], checkOn: String = "2026-12-20") -> [String: JSONValue] {
        ["appId": "Lumen Journal", "checkOn": .string(checkOn), "steps": .array(steps)]
    }

    @Test func aPlanIsKeptByImpactAndNumbered() async throws {
        let outcome = try await call(arguments([
            step("Portuguese subtitle", impact: "polish"),
            step("Show the free week in onboarding", impact: "revenue", area: "app"),
            step("Unblock 1.4", impact: "blocksReview", area: "release"),
        ]))
        #expect(outcome.isError == false)
        let plan = try #require(store.plan(for: "6450000001"))
        #expect(plan.steps.map(\.title) == ["Unblock 1.4", "Show the free week in onboarding", "Portuguese subtitle"])
        #expect(plan.steps.map(\.order) == [1, 2, 3])
        #expect(plan.client == "Claude Code")
        #expect(ProposePlanTool.dayText(plan.checkOn) == "2026-12-20")
        #expect(outcome.result["status"] == "proposed")
    }

    @Test func moreThanFiveStepsAreRefused() async throws {
        let steps = (1...6).map { step("Step number \($0)") }
        let outcome = try await call(arguments(steps))
        #expect(outcome.result["status"]?.stringValue == "refused")
        #expect(outcome.result.jsonString().contains("at most 5"))
        #expect(store.plan(for: "6450000001") == nil)
    }

    @Test func everyProblemIsListedAtOnce() {
        let drafts = [
            GrowPlanCheck.Draft(title: "A powerful new onboarding that shows every single plan", why: "", expected: "Expected: more trials!"),
            GrowPlanCheck.Draft(title: "Unblock 1.4", why: "1 blocker.", expected: "it ships"),
            GrowPlanCheck.Draft(title: "unblock 1.4", why: "1 blocker.", expected: "it ships"),
        ]
        let problems = GrowPlanCheck.problems(steps: drafts, checkOn: now.addingTimeInterval(21 * 86400), now: now)
        #expect(problems.contains { $0.hasPrefix("steps[0].title") })
        #expect(problems.contains("steps[0].why is empty: give the strongest evidence, with one number."))
        #expect(problems.contains { $0.contains("starts with “Expected”") })
        #expect(problems.contains { $0.contains("steps[0].expected has “!”") })
        #expect(problems.contains { $0.contains("uses “powerful”") })
        #expect(problems.contains("steps[2].title repeats another step; send each step once."))
    }

    @Test func theCheckOnDayIsAfterTodayAndWithin90Days() {
        let draft = [GrowPlanCheck.Draft(title: "Unblock 1.4", why: "1 blocker.", expected: "it ships")]
        #expect(GrowPlanCheck.problems(steps: draft, checkOn: now, now: now).contains { $0.hasPrefix("checkOn is today") })
        #expect(GrowPlanCheck.problems(steps: draft, checkOn: now.addingTimeInterval(120 * 86400), now: now).contains { $0.contains("at most 90") })
        #expect(GrowPlanCheck.problems(steps: draft, checkOn: now.addingTimeInterval(21 * 86400), now: now).isEmpty)
    }

    @Test func aDayThatIsntOneIsRefused() async throws {
        let outcome = try await call(arguments([step("Unblock 1.4")], checkOn: "20 Dec"))
        #expect(outcome.result["status"]?.stringValue == "refused")
        #expect(ProposePlanTool.day("2026-02-30") == nil)
        #expect(ProposePlanTool.day("2026-12-20") != nil)
    }

    @Test func anUnknownAreaIsRefusedWithTheCodes() async throws {
        await #expect(throws: MCPToolError.self) {
            try await call(arguments([step("Unblock 1.4", area: "website")]))
        }
    }

    @Test func aNewPlanKeepsWhatThePersonDecided() async throws {
        _ = try await call(arguments([step("Unblock 1.4", impact: "blocksReview", area: "release"), step("Italian promotional text")]))
        let first = try #require(store.plan(for: "6450000001"))
        store.accept(first.steps[1].id, appID: "6450000001")
        _ = try await call(arguments([step("Italian promotional text"), step("German keywords")]))
        let second = try #require(store.plan(for: "6450000001"))
        #expect(second.steps.first { $0.title == "Italian promotional text" }?.decision == .accepted)
        #expect(second.steps.first { $0.title == "German keywords" }?.decision == .suggested)
        #expect(store.acceptedSteps(appID: "6450000001").map(\.title) == ["Italian promotional text"])
    }

    @Test func layersAndTheAppsChangeAreKept() async throws {
        var item = step("Show the free week in onboarding", impact: "revenue", area: "app")
        if case var .object(object) = item {
            object["change"] = "A Premium page after the 3rd onboarding screen."
            object["confidence"] = 2
            object["details"] = "24 downloads in 28 days, none started a trial."
            item = .object(object)
        }
        _ = try await call(arguments([item]))
        let saved = try #require(store.plan(for: "6450000001")?.steps.first)
        #expect(saved.change == "A Premium page after the 3rd onboarding screen.")
        #expect(saved.confidence == .fairlySure)
        #expect(saved.details == "24 downloads in 28 days, none started a trial.")
    }

    @Test func theToolOffersEveryLayer() {
        let schema = tool.definition.inputSchema.jsonString()
        #expect(schema.contains("\"confidence\""))
        #expect(schema.contains("\"details\""))
        #expect(schema.contains("\"gloss\""))
        #expect(MCPToolbox.standard.tools.contains { $0.definition.name == "propose_plan" })
        #expect(AssistantChatSuggestions.section(forTool: "propose_plan") == .overview)
    }

    @Test func aTooLongWhyInAStepIsRefusedBeforeTheToolRuns() {
        let long = String(repeating: "w", count: 164)
        let arguments: [String: JSONValue] = ["steps": [["title": "Unblock 1.4", "why": .string(long)]]]
        let refusal = AssistantTextCheck.refusal(arguments, schema: tool.definition.inputSchema)
        #expect(refusal == "steps[0].why is 164 characters; at most 110. Move the rest to details.")
    }
}
#endif
