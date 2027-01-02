//
//  ProposeSubscriptionLevelsToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `propose_subscription_levels` and the levels `get_subscriptions` and
/// `propose_subscription` carry.
@MainActor
@Suite("propose_subscription_levels")
struct ProposeSubscriptionLevelsToolTests {
    private let changes = ChangeQueue()

    private func call(_ tool: some MCPTool, _ arguments: [String: JSONValue], client: String = "Claude Code") async throws -> MCPToolOutcome {
        let workspace = MCPTestFixtures.workspace(apps: MCPTestFixtures.apps, changes: changes)
        return try await tool.call(MCPToolArguments(arguments), in: MCPToolContext(workspace: workspace, clientName: client))
    }

    private func order(_ levels: [(String, Int)]) -> [String: JSONValue] {
        let list = levels.map { JSONValue.object(["productId": .string($0.0), "level": .int($0.1)]) }
        return ["appId": "Lumen Journal", "group": "lumen plus", "levels": .array(list), "confidence": 2]
    }

    private func subscriptions() async throws -> [JSONValue] {
        let outcome = try await call(GetSubscriptionsTool(), ["appId": "Lumen Journal"])
        return try #require(outcome.result["groups"]?.arrayValue?.first?["subscriptions"]?.arrayValue)
    }

    @Test func theOrderIsQueuedAsTheAssistants() async throws {
        let outcome = try await call(ProposeSubscriptionLevelsTool(), order([("lumen.plus.monthly", 2)]))
        #expect(outcome.result["status"] == "queued")
        let change = try #require(changes.changes.first)
        #expect(change.source == .assistant(client: "Claude Code"))
        #expect(outcome.result["changeIds"] == .array([.string(change.id)]))
        #expect(SubscriptionLevelsChangeBuilder.levels(in: change) == [SamplePricingCatalog.lumenMonthlyID: 2])

        let monthly = try #require(await subscriptions().first { $0["productId"] == "lumen.plus.monthly" })
        #expect(monthly["level"] == 1)
        #expect(monthly["queuedLevel"] == 2)
        let annual = try #require(await subscriptions().first { $0["productId"] == "lumen.plus.annual" })
        #expect(annual["queuedLevel"] == nil)
    }

    @Test(arguments: [[("lumen.plus.monthly", 3)], [("lumen.plus.monthly", 2), ("lumen.plus.annual", 2)], [("lumen.plus.monthly", 1)], [("other", 1)]])
    func whatCantBeAnOrderIsRefusedWithTheReason(_ levels: [(String, Int)]) async throws {
        let outcome = try await call(ProposeSubscriptionLevelsTool(), order(levels))
        #expect(outcome.result["status"] == "refused")
        #expect(outcome.result["reason"]?.stringValue?.isEmpty == false)
        #expect(changes.changes.isEmpty)
    }

    @Test func thePersonsOwnOrderIsLeftToThem() async throws {
        _ = try await call(ProposeSubscriptionLevelsTool(), order([("lumen.plus.monthly", 2)]), client: "Codex")
        let outcome = try await call(ProposeSubscriptionLevelsTool(), order([("lumen.plus.annual", 2)]))
        #expect(outcome.result["status"] == "refused")
        #expect(changes.changes.first?.source == .assistant(client: "Codex"))
    }

    @Test func aNewSubscriptionTakesALevel() async throws {
        let arguments: [String: JSONValue] = [
            "appId": "Lumen Journal", "group": "Lumen Plus", "referenceName": "Lumen Plus Weekly", "productId": "lumen.plus.weekly",
            "duration": "ONE_WEEK", "displayName": "Lumen Plus", "description": "Every prompt and theme", "price": .double(1.99),
        ]
        let beside = try await call(ProposeSubscriptionTool(), arguments)
        #expect(beside.result["level"] == 1, "Left out: beside the lowest")
        let below = try await call(ProposeSubscriptionTool(), arguments.merging(["level": 2]) { $1 })
        #expect(below.result["level"] == 2)
        #expect(changes.changes.first?.creation?.fields.first { $0.id == "level" }?.newValue == "Level 2")
        let refused = try await call(ProposeSubscriptionTool(), arguments.merging(["level": 3]) { $1 })
        #expect(refused.result["status"] == "refused")
    }

    @Test func theServerOffersIt() {
        #expect(MCPToolbox.standard.tool(named: "propose_subscription_levels") != nil)
        #expect(MCPEndpoint.instructions.contains("propose_subscription_levels"))
    }
}
#endif
