//
//  ReportAppChangeToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// report_app_change (board 100): how a Change the App… run ended, kept
/// for the sheet; refused with the reasons when its words break the rules
/// or a change comes without its files.
@MainActor
@Suite("Change the App MCP · report_app_change")
struct ReportAppChangeToolTests {
    private let store = ChangeAppStore()

    private func call(_ arguments: [String: JSONValue]) async throws -> MCPToolOutcome {
        let tool = ReportAppChangeTool(store: store, now: { LoopDebugData.createdAt })
        return try await tool.call(MCPToolArguments(arguments), in: MCPToolContext(workspace: MCPTestFixtures.workspace(), clientName: "Claude Code"))
    }

    private func begin() -> ChangeAppLink {
        store.begin(LoopDebugData.request, folder: LoopDebugData.folder, baseBranch: "main")
    }

    @Test func aChangeIsKeptWithItsFiles() async throws {
        let link = begin()
        let outcome = try await call([
            "linkId": .string(link.id), "status": "changed", "summary": "Onboarding now ends on a Premium page with the free week.",
            "files": [["path": "Onboarding/OnboardingView.swift", "added": 52, "removed": 4], ["path": "Localizable.xcstrings", "added": 46, "languages": 23]],
            "built": true, "testsPassed": 14, "testsFailed": 0, "commit": "3f9c2e1", "commits": 1,
        ])
        #expect(outcome.isError == false)
        let saved = try #require(store.link(link.id))
        #expect(saved.phase == .changed)
        #expect(saved.report?.files.count == 2)
        #expect(saved.report?.diffFiles.last?.pill == "23 languages")
        #expect(saved.report?.commit == "3f9c2e1")
    }

    @Test func aFailureKeepsWhereAndWhy() async throws {
        let link = begin()
        _ = try await call([
            "linkId": .string(link.id), "status": "failed", "built": false, "commits": 2,
            "problem": ["file": "OnboardingView.swift", "line": 88, "message": "“PremiumOfferPage” isn’t in the Lumen target."],
        ])
        let saved = try #require(store.link(link.id))
        #expect(saved.phase == .failed)
        #expect(saved.report?.problemPlace == "OnboardingView.swift, line 88")
    }

    @Test func anUnknownLinkIsRefused() async throws {
        let outcome = try await call(["linkId": "change-nope", "status": "changed"])
        #expect(outcome.result["status"]?.stringValue == "refused")
    }

    @Test func aChangeWithoutFilesOrWithBannedWordsIsRefused() {
        var report = LoopDebugData.changed
        report.files = []
        report.summary = "Onboarding is seamlessly better!"
        let problems = ChangeAppReportCheck.problems(report)
        #expect(problems.contains("files is empty: send the files git diff --numstat lists for the branch."))
        #expect(problems.contains("summary has “!”; Atlas never writes it. Rewrite it plainly."))
        #expect(problems.contains("summary uses “seamlessly”; Atlas never writes it. Rewrite it without it."))
    }

    @Test func aFailureNeedsWhatFailed() {
        var report = LoopDebugData.failed
        report.problem = nil
        #expect(ChangeAppReportCheck.problems(report) == ["problem is missing: send {file, line, message} for what failed."])
        #expect(ChangeAppReportCheck.problems(LoopDebugData.failed).isEmpty)
    }

    @Test func theToolIsListed() {
        #expect(MCPToolbox.standard.tools.contains { $0.definition.name == "report_app_change" })
        #expect(ReportAppChangeTool().definition.isReadOnly == false)
    }
}
#endif
