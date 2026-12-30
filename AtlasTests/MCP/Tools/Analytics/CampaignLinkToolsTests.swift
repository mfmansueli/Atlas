//
//  CampaignLinkToolsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `get_campaign_links` and `propose_campaign_link`: a suggestion waits in
/// Analytics → Links, and a link without a number is never 0.
@MainActor
@Suite("Campaign links over MCP")
struct CampaignLinkToolsTests {
    private let links = CampaignLinkStore()

    private func context(allowed: Set<MCPProposalKind> = Set(MCPProposalKind.allCases), client: String = "Claude Code") -> MCPToolContext {
        var workspace = MCPTestFixtures.workspace()
        workspace.linkAccount = { DebugCampaignLinksData.account }
        var context = MCPToolContext(workspace: workspace, clientName: client)
        context.allowedProposals = allowed
        return context
    }

    private func read(_ campaigns: CampaignLinksDebugSetup.Campaigns = .board) async throws -> JSONValue {
        let tool = GetCampaignLinksTool(store: DebugCampaignLinksData.store(campaigns), links: links)
        return try await tool.call(MCPToolArguments(["appId": "Lumen Journal"]), in: context()).result
    }

    private func propose(_ arguments: [String: JSONValue], in context: MCPToolContext? = nil) async throws -> MCPToolOutcome {
        var all: [String: JSONValue] = ["appId": "Lumen Journal", "why": "34 people a week come from reddit.com."]
        all.merge(arguments) { $1 }
        return try await ProposeCampaignLinkTool(store: links).call(MCPToolArguments(all), in: context ?? self.context())
    }

    @Test func bothAreInTheToolboxAndTheInstructions() {
        for name in ["get_campaign_links", "propose_campaign_link"] {
            #expect(MCPToolbox.standard.toolNames.contains(name))
            #expect(MCPEndpoint.instructions.contains(name))
        }
        #expect(GetCampaignLinksTool().definition.isReadOnly)
        #expect(!ProposeCampaignLinkTool().definition.isReadOnly)
        #expect(ProposeCampaignLinkTool().definition.proposalKind == .storeText)
    }

    @Test func readingGivesEachLinkWithItsNumbers() async throws {
        links.load(DebugCampaignLinksData.file(links: DebugCampaignLinksData.links))
        let rows = try #require(try await read()["links"]?.arrayValue)
        #expect(rows.compactMap { $0["name"]?.stringValue } == ["Newsletter December", "Instagram bio", "Launch post", "Podcast"])
        #expect(rows[0]["downloads"] == .int(84))
        #expect(rows[0]["downloadRate"]?["status"] == "measured")
        #expect(rows[3]["status"] == "fewerThan5")
        #expect(rows[3]["downloads"] == .null)
        #expect(rows[1]["pageId"]?.stringValue == DebugCampaignLinksData.diary.id)
    }

    @Test func aCampaignMadeElsewhereSaysSo() async throws {
        links.load(DebugCampaignLinksData.file())
        let result = try await read(.elsewhere)
        #expect(result["links"]?.arrayValue?.allSatisfy { $0["madeInAtlas"] == .bool(false) } == true)
        #expect(result["hasProviderNumber"] == .bool(true))
    }

    @Test func aSuggestionWaitsForThePerson() async throws {
        let outcome = try await propose(["name": "Reddit AMA", "details": "reddit.com brought 134 page views."])
        #expect(outcome.result["status"] == "suggested")
        // Without the number, the assistant is told who gives it.
        #expect(outcome.result["providerNumber"] != nil)
        let own = links.links(for: DebugFixtures.AppID.lumen)
        #expect(own.links.isEmpty)
        #expect(own.suggestions.map(\.name) == ["Reddit AMA"])
        #expect(own.suggestions.first?.layers?.details != nil)
    }

    @Test(arguments: ["Boletín", "A name that is a good deal longer than thirty"])
    func aNameAppleWouldntTakeIsRefused(name: String) async throws {
        let outcome = try await propose(["name": .string(name)])
        #expect(outcome.result["status"] == "refused")
        #expect(links.links(for: DebugFixtures.AppID.lumen).suggestions.isEmpty)
    }

    @Test func aLinkNeedsAName() async throws {
        await #expect(throws: MCPToolError.self) { _ = try await propose(["name": ""]) }
        #expect(links.links(for: DebugFixtures.AppID.lumen).suggestions.isEmpty)
    }

    @Test func aNameThatExistsIsRefused() async throws {
        links.load(DebugCampaignLinksData.file(links: DebugCampaignLinksData.links))
        #expect(try await propose(["name": "podcast"]).result["status"] == "refused")
    }

    @Test func aPageHasToExist() async throws {
        await #expect(throws: MCPToolError.self) { _ = try await propose(["name": "Reddit AMA", "pageId": "nope"]) }
        let outcome = try await propose(["name": "Reddit AMA", "pageId": .string(SampleProductPagesData.PageID.prompts)])
        #expect(outcome.result["status"] == "suggested")
        #expect(links.links(for: DebugFixtures.AppID.lumen).suggestions.first?.page?.name == "Prompts")
    }

    @Test func withoutPermissionItsRefused() async throws {
        #expect(try await propose(["name": "Reddit AMA"], in: context(allowed: [])).result["status"] == "refused")
    }

    @Test func withdrawTakesBackOnlyYourOwn() async throws {
        _ = try await propose(["name": "Reddit AMA"])
        let other = try await propose(["name": "Reddit AMA", "withdraw": true], in: context(client: "Codex"))
        #expect(other.result["status"] == "refused")
        let own = try await propose(["name": "reddit ama", "withdraw": true])
        #expect(own.result["status"] == "withdrawn")
        #expect(links.links(for: DebugFixtures.AppID.lumen).suggestions.isEmpty)
    }
}
#endif
