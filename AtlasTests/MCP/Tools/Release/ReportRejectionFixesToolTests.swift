//
//  ReportRejectionFixesToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `report_rejection_fixes`: rows for the version card, refused when they
/// don't fit it, and nothing sent to Apple.
@MainActor
@Suite("MCP · report_rejection_fixes")
struct ReportRejectionFixesToolTests {
    private let fixtures = MCPReleaseFixtures(.rejected)
    private let store = RejectionStore()

    private func report(_ fixes: [JSONValue], summary: String = "the demo account didn’t sign in.", version: String = "1.4") async throws -> MCPToolOutcome {
        let tool = ReportRejectionFixesTool(store: store, now: { SampleReleaseData.today })
        return try await tool.call(
            MCPToolArguments(["appId": "Lumen", "version": .string(version), "summary": .string(summary), "fixes": .array(fixes)]), in: fixtures.context()
        )
    }

    private func fix(_ title: String, line: String = "You type the password", place: String = "reviewInformation") -> JSONValue {
        ["title": .string(title), "line": .string(line), "place": .string(place)]
    }

    @Test func theFixesReachTheVersionCard() async throws {
        let outcome = try await report([fix("Update the demo account"), fix("Reply to App Review", line: "You send it", place: "reply")])
        #expect(!outcome.isError)
        let kept = try #require(store.report(for: DebugFixtures.AppID.lumen, version: "1.4"))
        #expect(kept.fixes.map(\.place) == [.reviewInformation, .reply])
        #expect(kept.fixes.map(\.id) == ["fix-1", "fix-2"])
        #expect(kept.client == "Claude Code")
        #expect(fixtures.changes.changes.isEmpty, "it changes nothing")
        #expect(fixtures.release.actions.isEmpty)
    }

    @Test func whatDoesntFitTheCardIsRefusedWithTheReasons() async throws {
        let long = String(repeating: "word ", count: 9)
        let outcome = try await report([fix(long)], summary: String(repeating: "a", count: 91))
        #expect(outcome.result["status"]?.stringValue == "refused")
        #expect(store.reports.isEmpty)
        for refused in try await [report([]), report([fix("Update the demo account!")])] {
            #expect(refused.result["status"]?.stringValue == "refused")
        }
        await #expect(throws: MCPToolError.self) { try await report([fix("Update the demo account")], version: " ") }
    }

    @Test func aPlaceAtlasDoesntKnowIsRefused() async {
        await #expect(throws: MCPToolError.self) { try await report([fix("Update the demo account", place: "somewhere")]) }
    }

    @Test func theChecksNameTheField() {
        let fixes = [RejectionFix(id: "fix-1", title: "Update it", line: "", place: .app)]
        #expect(RejectionCheck.problems(summary: "a reason.", fixes: fixes) == ["fixes[0].line is empty: say who does what, in a few words."])
        #expect(RejectionCheck.problems(summary: "", fixes: []).count == 2)
    }
}
#endif
