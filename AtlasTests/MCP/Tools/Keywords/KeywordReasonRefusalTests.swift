//
//  KeywordReasonRefusalTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What an assistant may say of a keyword, at the tools that change them:
/// what was counted, never a judgement (README-DS §25).
@MainActor
@Suite("Keyword reasons over MCP")
struct KeywordReasonRefusalTests {
    private let fixtures = WordsFixtures()

    private func context() -> MCPToolContext {
        var workspace = MCPTestFixtures.workspace(apps: [StorePageContentFixtures.app], changes: fixtures.queue, storePage: fixtures.services)
        workspace.suggestions = fixtures.suggestions
        var context = MCPToolContext(workspace: workspace, clientName: "Claude Code")
        context.allowedProposals = Set(MCPProposalKind.allCases)
        return context
    }

    private func suggest(field: String = "keywords", value: String = "diary,mood,prompts", reason: String) async throws -> JSONValue? {
        let item: JSONValue = ["area": "store", "locale": "en-US", "field": .string(field), "value": .string(value), "reason": .string(reason)]
        let outcome = try await SuggestFieldsTool().call(MCPToolArguments(["appId": "app1", "items": [item]]), in: context())
        return outcome.result["results"]?.arrayValue?.first
    }

    @Test(arguments: ["It ranks higher.", "Less competition than “memories”.", "Popularity 36, against 29."])
    func suggestFieldsRefusesAJudgement(reason: String) async throws {
        let result = try #require(try await suggest(reason: reason))
        #expect(result["status"] == "refused" || result["error"] != nil, "\(result)")
        #expect(fixtures.suggestions.all(for: StorePageContentFixtures.app.id).isEmpty)
    }

    @Test func countsAreFine() async throws {
        let result = try await suggest(reason: "Lumen has daily prompts. 5 of 10 apps have 1,000 ratings or more.")
        #expect(result?["status"] == "queued")
    }

    /// The rule is for keywords: a subtitle's reason isn't about counting.
    @Test func otherFieldsArentHeldToIt() async throws {
        let result = try await suggest(field: "subtitle", value: "Private diary, daily prompts", reason: "The old one is hard to read.")
        #expect(result?["status"] == "queued")
    }

    @Test func proposeListingTextChecksTheDetailsToo() async throws {
        let arguments: [String: JSONValue] = [
            "appId": "app1", "locale": "en-US", "field": "keywords", "text": "diary,mood,prompts", "details": "Low difficulty.",
        ]
        await #expect(throws: MCPToolError.self) {
            try await ProposeListingTextTool().call(MCPToolArguments(arguments), in: context())
        }
        #expect(fixtures.queue.changes.isEmpty)
    }
}
