//
//  ReportAppChangeTool.swift
//  Atlas
//

import Foundation

/// `report_app_change` (board 100): how a Change the App… run ended. The
/// files it changed (from `git diff --numstat`), whether the app built and
/// its tests passed, the commit on the branch, or where the build failed.
/// Atlas writes the sheet's lines from these facts; the summary and the
/// problem's message are checked like any card text and refused with the
/// reasons, so the assistant rewrites them.
struct ReportAppChangeTool: MCPTool {
    var store = ChangeAppStore.shared
    var now: () -> Date = { .now }

    static let fileLimit = 40

    let definition = MCPToolDefinition(
        name: "report_app_change",
        title: "Report a change to the app's code",
        description: """
        Ends a Change the App… run: what you changed in the app's code on the branch Atlas named, for the person to \
        review before uploading a build from Xcode. Send `linkId` (from the request), `status` (changed, or failed when \
        the build or tests fail or you couldn't make the change), `summary` (what the app does now, one sentence, at most \
        \(AssistantTextLimits.why) characters), `files` (up to \(ReportAppChangeTool.fileLimit) {path, added, removed, isNew, \
        languages} from git diff --numstat against the base branch; languages for a strings catalog), `built`, \
        `testsPassed`, `testsFailed`, `commit` (the short hash on the branch) and `commits`. For a failure add `problem` \
        {file, line, message}: message says what's wrong in one sentence, at most \(AssistantTextLimits.why) characters. \
        Never merge, push, archive or upload.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "linkId": MCPToolDefinition.string("The change's id, from Change the App…'s request."),
                "status": ["type": "string", "enum": ["changed", "failed"]],
                "summary": MCPToolDefinition.string("What the app does now, one sentence, at most \(AssistantTextLimits.why) characters."),
                "files": [
                    "type": "array",
                    "description": .string("The files changed: {path, added, removed, isNew, languages}."),
                    "items": ["type": "object"],
                ],
                "built": ["type": "boolean", "description": "The app built after the change."],
                "testsPassed": ["type": "integer"],
                "testsFailed": ["type": "integer"],
                "commit": MCPToolDefinition.string("The short commit hash on the branch."),
                "commits": ["type": "integer", "description": "Commits on the branch."],
                "problem": [
                    "type": "object",
                    "description": .string("For a failure: {file, line, message}."),
                    "properties": [
                        "file": MCPToolDefinition.string("The file, e.g. OnboardingView.swift."),
                        "line": ["type": "integer"],
                        "message": MCPToolDefinition.string("What's wrong, one sentence, at most \(AssistantTextLimits.why) characters."),
                    ],
                ],
            ],
            required: ["linkId", "status"]
        ),
        changesState: true
    )

    func call(_ arguments: MCPToolArguments, in _: MCPToolContext) async throws -> MCPToolOutcome {
        let linkID = try arguments.string("linkId")
        guard let link = store.link(linkID) else {
            return .refused("No Change the App… request has linkId “\(linkID)”. Use the id from the request.", target: "Change the App")
        }
        let target = "\(link.request.appName) · Change the App"
        guard let status = try ChangeAppReport.Status(rawValue: arguments.string("status")) else {
            throw MCPToolError.invalidArgument(name: "status", expected: "changed or failed")
        }
        let report = try ChangeAppReport(
            status: status, summary: arguments.optionalString("summary")?.trimmingCharacters(in: .whitespacesAndNewlines),
            files: Self.files(arguments), built: arguments.optionalBool("built"), testsPassed: arguments.optionalInt("testsPassed"),
            testsFailed: arguments.optionalInt("testsFailed"), commit: arguments.optionalString("commit"),
            commits: arguments.optionalInt("commits"), problem: Self.problem(arguments), reportedAt: now()
        )
        let problems = ChangeAppReportCheck.problems(report)
        if !problems.isEmpty {
            return .refused(problems.joined(separator: " "), target: target, details: ["problems": .array(problems.map(JSONValue.string))])
        }
        store.report(report, linkID: linkID)
        let result: [String: JSONValue] = [
            "status": "reported", "branch": .string(link.branch), "files": .int(report.files.count),
            "next": "The person reviews the branch and uploads a build from Xcode; Atlas follows it into App Store Connect.",
        ]
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [MCPToolOutcome.LogLine(target: target, outcome: .proposed)])
    }

    private static func files(_ arguments: MCPToolArguments) throws -> [ChangeAppReport.File] {
        try (arguments.optionalArray("files") ?? []).prefix(fileLimit).compactMap { value in
            guard let path = value["path"]?.stringValue, !path.isEmpty else { return nil }
            return ChangeAppReport.File(
                path: path, added: max(0, value["added"]?.intValue ?? 0), removed: max(0, value["removed"]?.intValue ?? 0),
                isNew: value["isNew"]?.boolValue ?? false, languages: value["languages"]?.intValue
            )
        }
    }

    private static func problem(_ arguments: MCPToolArguments) throws -> ChangeAppReport.Problem? {
        guard let object = try arguments.optionalObject("problem"),
              let message = object["message"]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines), !message.isEmpty
        else { return nil }
        return ChangeAppReport.Problem(file: object["file"]?.stringValue, line: object["line"]?.intValue, message: message)
    }
}
