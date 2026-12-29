//
//  ProposePlanTool.swift
//  Atlas
//

import Foundation

/// `propose_plan` (board 99): the grow plan Make a Grow Plan asks for. Up
/// to five steps ordered by impact, each with what to expect by one
/// check-on day, shown on Overview as the numbered order of “When you
/// have time”, and compact in the Autopilot bar. A new plan takes the old one's place; steps the person
/// already accepted keep their decision when the new plan has them too.
/// Nothing is pushed: a step opens where it's done.
struct ProposePlanTool: MCPTool {
    var store = GrowPlanStore.shared
    var now: () -> Date = { .now }

    let definition = MCPToolDefinition(
        name: "propose_plan",
        title: "Propose a grow plan",
        description: """
        Sends an app's grow plan to Atlas: up to \(GrowPlan.stepLimit) steps that would bring the most downloads, trials \
        and paid subscribers, shown on Overview in order, under “When you have time”. Read first: get_overview (forAPlan has the funnel's headline, \
        what blocks submitting, the changes still being measured and the current plan), get_analytics_funnel, \
        get_analytics_changes, get_prices and get_review_risks. Order by impact: blocksReview first, then revenue, reach and \
        polish. Each step: `title` (what to do, at most \(AssistantTextLimits.titleWords) words, e.g. “Show the free week in \
        onboarding”), `why` (the strongest evidence, one number), `expected` (what to see by checkOn, at most \
        \(GrowPlanCheck.expectedCharacters) characters, without “Expected:”, e.g. “about 1 in 10 start a trial”), `impact` \
        (\(GrowPlanImpact.codes)), `area` (where it's done: \(GrowPlanArea.codes); app is a change in the app's own code, \
        made by Change the App… on a branch, with `change` saying what changes), optional `note`, details, confidence \
        and gloss. One `checkOn` (YYYY-MM-DD) for the whole plan, about 3 weeks out: Atlas checks how every step did that day. \
        Skip what get_analytics_changes still measures. Atlas refuses a plan with the reasons (too many steps, a long \
        title, “!”, a repeated step) so you can send it again. It replaces the plan before and changes nothing else: the \
        person accepts each step, and then you send the fixes with the propose_ and suggest_ tools.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "checkOn": MCPToolDefinition.string("The day Atlas checks every step, YYYY-MM-DD, about 3 weeks out."),
                "steps": [
                    "type": "array",
                    "description": .string("1 to \(GrowPlan.stepLimit) steps, most impact first."),
                    "items": MCPToolDefinition.schema(ProposePlanTool.stepProperties, required: ["title", "why", "expected", "impact", "area"]),
                ],
            ],
            required: ["appId", "checkOn", "steps"]
        ),
        changesState: true
    )

    static let stepProperties: [String: JSONValue] = MCPToolDefinition.withLayers([
        "title": MCPToolDefinition.string("What to do, at most \(AssistantTextLimits.titleWords) words and \(AssistantTextLimits.titleCharacters) characters."),
        "why": MCPToolDefinition.why("The strongest evidence for the step, with one number."),
        "expected": MCPToolDefinition.string(
            "What to see by checkOn, at most \(GrowPlanCheck.expectedCharacters) characters, without “Expected:”."
        ),
        "impact": ["type": "string", "enum": .array(GrowPlanImpact.allCases.map { .string($0.rawValue) })],
        "area": ["type": "string", "enum": .array(GrowPlanArea.allCases.map { .string($0.rawValue) })],
        "order": ["type": "integer", "description": "Optional: the step's place among steps of the same impact, 1 first."],
        "change": MCPToolDefinition.string("With area app: what changes in the app's code, one sentence."),
        "note": MCPToolDefinition.string("Optional: a short line under the step, e.g. what it replaces."),
        "gloss": MCPToolDefinition.glossProperty,
    ])

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let target = "\(app.name) · Grow plan"
        guard let checkOn = try Self.day(arguments.string("checkOn")) else {
            return .refused("checkOn isn't a day: send YYYY-MM-DD, e.g. 2026-12-20.", target: target)
        }
        let items = try arguments.array("steps").map { MCPToolArguments($0.objectValue ?? [:]) }
        let steps = try items.enumerated().map { index, item in try Self.step(item, index: index) }
        let drafts = steps.map { GrowPlanCheck.Draft(title: $0.title, why: $0.why, expected: $0.expected, change: $0.change, note: $0.note) }
        let problems = GrowPlanCheck.problems(steps: drafts, checkOn: checkOn, now: now())
        if !problems.isEmpty {
            return .refused(problems.joined(separator: " "), target: target, details: ["problems": .array(problems.map(JSONValue.string))])
        }
        let plan = Self.plan(
            steps: steps, appID: app.id, client: context.clientName, checkOn: checkOn, now: now(), keeping: store.plan(for: app.id)
        )
        store.set(plan)
        let result: [String: JSONValue] = [
            "status": "proposed",
            "planId": .string(plan.id),
            "showsIn": "Overview → When you have time, and the Autopilot bar",
            "checkOn": .string(Self.dayText(checkOn)),
            "steps": .array(plan.steps.map { ["id": .string($0.id), "order": .int($0.order), "title": .string($0.title)] }),
            "next": "The person opens each step on Overview and decides; nothing is sent until then.",
        ]
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [MCPToolOutcome.LogLine(target: target, outcome: .proposed)])
    }

    /// One step as sent, before ordering.
    static func step(_ item: MCPToolArguments, index: Int) throws -> GrowPlanStep {
        let impactCode = try item.string("impact")
        guard let impact = GrowPlanImpact(rawValue: impactCode) else {
            throw MCPToolError.invalidArgument(name: "steps[\(index)].impact", expected: GrowPlanImpact.codes)
        }
        guard let area = try GrowPlanArea(rawValue: item.string("area")) else {
            throw MCPToolError.invalidArgument(name: "steps[\(index)].area", expected: GrowPlanArea.codes)
        }
        let trimmed: (String?) -> String? = { text in
            text.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.flatMap { $0.isEmpty ? nil : $0 }
        }
        return try GrowPlanStep(
            id: "step-\(UUID().uuidString.prefix(8).lowercased())", order: item.optionalInt("order") ?? index + 1,
            title: item.string("title").trimmingCharacters(in: .whitespacesAndNewlines),
            why: item.string("why").trimmingCharacters(in: .whitespacesAndNewlines),
            expected: item.string("expected").trimmingCharacters(in: .whitespacesAndNewlines),
            impact: impact, area: area, change: trimmed(item.optionalString("change")), note: trimmed(item.optionalString("note")),
            layers: item.layers()
        )
    }

    /// The plan: by impact, then the assistant's order, numbered 1…; a
    /// step the old plan had (same title) keeps the person's decision.
    static func plan(
        steps: [GrowPlanStep], appID: StoreApp.ID, client: String, checkOn: Date, now: Date, keeping old: GrowPlan?
    ) -> GrowPlan {
        let sorted = steps.enumerated().sorted { lhs, rhs in
            if lhs.element.impact != rhs.element.impact { return lhs.element.impact < rhs.element.impact }
            if lhs.element.order != rhs.element.order { return lhs.element.order < rhs.element.order }
            return lhs.offset < rhs.offset
        }
        let kept = Dictionary((old?.steps ?? []).map { ($0.title.lowercased(), $0) }) { first, _ in first }
        let numbered = sorted.enumerated().map { number, entry in
            var step = entry.element
            step.order = number + 1
            if let before = kept[step.title.lowercased()], before.decision != .suggested {
                step.id = before.id
                step.decision = before.decision
                step.decidedAt = before.decidedAt
            }
            return step
        }
        return GrowPlan(
            id: "plan-\(UUID().uuidString.prefix(8).lowercased())", appID: appID, client: client, createdAt: now, checkOn: checkOn,
            steps: numbered
        )
    }

    /// “2026-12-20” as noon that day, in the person's calendar.
    static func day(_ text: String, calendar: Calendar = .current) -> Date? {
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
        let components = DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12)
        guard let date = calendar.date(from: components), calendar.component(.day, from: date) == parts[2] else { return nil }
        return date
    }

    static func dayText(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
