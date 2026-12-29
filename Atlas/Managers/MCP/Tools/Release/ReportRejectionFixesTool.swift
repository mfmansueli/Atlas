//
//  ReportRejectionFixesTool.swift
//  Atlas
//

import Foundation

/// `report_rejection_fixes`: what App Review's message asks for, as rows
/// of the Overview's version card. It changes nothing: each row opens the
/// place where the person makes the fix.
struct ReportRejectionFixesTool: MCPTool {
    var store = RejectionStore.shared
    var now: () -> Date = { .now }

    let definition = MCPToolDefinition(
        name: "report_rejection_fixes",
        title: "Report the fixes for a rejection",
        description: """
        After the person pasted App Review's message about a rejected version: why it was rejected and what to fix, shown \
        in the version card on Overview (“Read 3 fixes, then submit 1.2.2 again”). `summary`: the reason, one sentence of \
        at most \(RejectionCheck.summaryCharacters) characters in lowercase, read after “read Apple’s message:”, e.g. “the \
        demo account didn’t sign in.” `fixes`: 1 to \(RejectionReport.fixLimit), the one that matters most first, each \
        with `title` (what to do, at most \(AssistantTextLimits.titleWords) words), `line` (who does what, at most \
        \(RejectionCheck.lineCharacters) characters, e.g. “You type the password”) and `place` (where it's made: \
        \(RejectionFixPlace.codes); reply is the answer to App Review, written in App Store Connect; app is a change in \
        the app's code and a new build). Say only what the message says: never guess a reason Apple didn't give. Send \
        texts to change with suggest_fields too. It replaces the fixes sent before, and changes nothing else.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "version": MCPToolDefinition.string("The rejected version, e.g. 1.2.2."),
                "summary": MCPToolDefinition.string("Why Apple rejected it, one short sentence in lowercase."),
                "fixes": [
                    "type": "array",
                    "description": .string("1 to \(RejectionReport.fixLimit) fixes, the one that matters most first."),
                    "items": MCPToolDefinition.schema(
                        [
                            "title": MCPToolDefinition.string("What to do, at most \(AssistantTextLimits.titleWords) words."),
                            "line": MCPToolDefinition.string("Who does what, at most \(RejectionCheck.lineCharacters) characters."),
                            "place": ["type": "string", "enum": .array(RejectionFixPlace.allCases.map { .string($0.rawValue) })],
                        ],
                        required: ["title", "line", "place"]
                    ),
                ],
            ],
            required: ["appId", "version", "summary", "fixes"]
        ),
        changesState: true
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let target = "\(app.name) · Rejection"
        let summary = try arguments.string("summary").trimmingCharacters(in: .whitespacesAndNewlines)
        let version = try arguments.string("version").trimmingCharacters(in: .whitespacesAndNewlines)
        let items = try arguments.array("fixes").map { MCPToolArguments($0.objectValue ?? [:]) }
        let fixes = try items.enumerated().map { index, item in try Self.fix(item, index: index) }
        var problems = RejectionCheck.problems(summary: summary, fixes: fixes)
        if version.isEmpty { problems.append("version is empty: send the rejected version, e.g. 1.2.2.") }
        if !problems.isEmpty {
            return .refused(problems.joined(separator: " "), target: target, details: ["problems": .array(problems.map(JSONValue.string))])
        }
        store.set(RejectionReport(
            appID: app.id, versionString: version, client: context.clientName, receivedAt: now(), summary: summary, fixes: fixes
        ))
        let result: [String: JSONValue] = [
            "status": "reported",
            "showsIn": "Overview → the version card",
            "fixes": .array(fixes.map { ["id": .string($0.id), "title": .string($0.title)] }),
            "next": "The person makes each fix and submits the version again; nothing is sent until then.",
        ]
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [MCPToolOutcome.LogLine(target: target, outcome: .proposed)])
    }

    static func fix(_ item: MCPToolArguments, index: Int) throws -> RejectionFix {
        guard let place = try RejectionFixPlace(rawValue: item.string("place")) else {
            throw MCPToolError.invalidArgument(name: "fixes[\(index)].place", expected: RejectionFixPlace.codes)
        }
        return try RejectionFix(
            id: "fix-\(index + 1)",
            title: item.string("title").trimmingCharacters(in: .whitespacesAndNewlines),
            line: item.string("line").trimmingCharacters(in: .whitespacesAndNewlines), place: place
        )
    }
}
