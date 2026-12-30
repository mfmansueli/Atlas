//
//  ProposeAppTagTool.swift
//  Atlas
//

import Foundation

/// `propose_app_tag`: one tag to hide, or to show again, with why. It's a
/// field suggestion like the others (`MCPSuggestionSession`), so it shows on
/// the tag's row, counts in the badges and goes in Accept All. Hiding the
/// last tag shown and reasons about performance are refused
/// (`MCPAppTagCheck`).
struct ProposeAppTagTool: MCPTool {
    let definition = MCPToolDefinition(
        name: "propose_app_tag",
        title: "Propose hiding or showing an App Tag",
        description: """
        Proposes hiding one of the tags Apple gave an app in the United States, or showing one again. Read get_app_tags \
        first and use its names. It waits on the tag's row in App Information → App Tags until the person accepts it; \
        then it's queued in Review & Push for them to push. Propose hiding a tag only when the app doesn't do what it \
        says, so people who tap it won't find what they expect, with file and line as evidence. Refused \
        (invalid_value): hiding the last tag shown, counting what's queued and suggested already, and a reason about \
        downloads, impressions, conversion, ranking or performance, because Apple gives no such data for tags. Status is \
        queued, unchanged (it's already that way, or you proposed it already), updated, replaced or refused with a code \
        and a reason. Never say when a change shows, or how many tags Apple shows: Apple documents neither. Take it back \
        with withdraw_suggestion. Pass run (from begin_suggestions) during Suggest Everything.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "tag": MCPToolDefinition.string("The tag's name, from get_app_tags."),
                "action": ["type": "string", "enum": ["hide", "show"], "description": "hide it, or show it again."],
                "why": MCPToolDefinition.why("What the app does or doesn't do that the tag promises."),
                "evidence": [
                    "type": "array",
                    "items": MCPToolDefinition.schema(
                        ["kind": MCPToolDefinition.string("code, review, …"), "ref": MCPToolDefinition.string("What to look at, e.g. Lumen/Home.swift:18.")],
                        required: ["kind", "ref"]
                    ),
                ],
                "run": MCPToolDefinition.string("The Suggest Everything run begin_suggestions returned, if this is part of one."),
            ]),
            required: ["appId", "tag", "action", "why"]
        ),
        proposalKind: .appInformation
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        guard let store = context.workspace.suggestions else {
            throw MCPToolError.unavailable(String(localized: "Suggestions aren’t available right now. Ask the person to open Atlas."))
        }
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let runID = try arguments.optionalString("run")
        if let stopped = MCPComplianceRunTarget.stoppedRun(runID, context: context) {
            let line = MCPToolOutcome.LogLine(target: app.name, outcome: .refused, reason: stopped.reason)
            return MCPToolOutcome(result: .object(stopped.json), isError: false, logLines: [line])
        }
        // The same item `suggest_fields` would take for the page.
        var item = arguments.values
        item["area"] = "info"
        item["page"] = .string(AppInformationPage.appTags.rawValue)
        item["field"] = try .string(arguments.string("tag"))
        item["value"] = try .string(arguments.string("action"))
        item["reason"] = try .string(arguments.string("why"))
        let items = try [MCPSuggestionItem(item)]
        var session = try await MCPSuggestionSession(app: app, items: items, store: store, context: context, applies: false, runID: runID)
        let settled = session.suggest(items[0])
        var result = settled.result
        result["tag"] = result.removeValue(forKey: "field")
        result["page"] = nil
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [settled.logLine])
    }
}
