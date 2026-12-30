//
//  GetOfferResultsToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// get_offer_results gives the assistant the numbers Pricing → Results
/// shows: bounds and Too few for small counts, never 0%.
@MainActor
@Suite("get_offer_results")
struct GetOfferResultsToolTests {
    private typealias Fixtures = MCPPricingFixtures

    private func read(_ sample: DebugOfferResults.Sample, state: SalesState = .ready, queued: [PendingChange] = []) async throws -> MCPToolOutcome {
        var pricing = SamplePricingServices()
        pricing.offerInput = DebugOfferResults.input(sample, salesState: state)
        var workspace = MCPTestFixtures.workspace(changes: ChangeQueue(changes: queued), pricing: pricing)
        let records = DebugOfferResults.records(sample)
        workspace.pushHistory = { records }
        let tool = GetOfferResultsTool(now: { DebugOfferResults.today })
        return try await tool.call(
            MCPToolArguments(["appId": .string(Fixtures.lumen)]), in: MCPToolContext(workspace: workspace, clientName: Fixtures.client)
        )
    }

    @Test func registered() {
        #expect(MCPToolbox.standard.toolNames.contains("get_offer_results"))
    }

    @Test func aSmallCountIsABoundNotZero() async throws {
        let outcome = try await read(.small)
        #expect(outcome.result["state"] == "ready")
        let trials = try #require(outcome.result["trials"])
        #expect(trials["title"] == "Trials: fewer than 1 in 10 start one")
        let tile = try #require(trials["tiles"]?.arrayValue?.first)
        #expect(tile["metric"] == "trialStartsPerDownload")
        #expect(tile["value"] == "Under 1 in 10")
        #expect(tile["count"] == 0)
        #expect(tile["total"] == 24)
        #expect(tile["verdict"] == "tooFew")
        #expect(tile["howSure"] == "notVerySure")
        #expect(tile["under"]?.doubleValue ?? 1 < 0.1)
        #expect(trials["timeToAnswer"]?["weeks"] != nil)
        #expect(outcome.logLines.first?.outcome == .read)
    }

    @Test func eachChangeHasItsRows() async throws {
        let outcome = try await read(.big)
        let changes = try #require(outcome.result["changes"]?.arrayValue)
        let offer = try #require(changes.first { $0["kind"] == "introductoryOffer" })
        #expect(offer["state"] == "pushed")
        #expect(offer["live"] == "2026-10-12")
        let rows = try #require(offer["rows"]?.arrayValue)
        let matters = try #require(rows.first { $0["whatMatters"] == true })
        #expect(matters["metric"] == "paidPerDownload")
        #expect(matters["verdict"] == "worse")
        let price = try #require(changes.first { $0["kind"] == "price" })
        #expect(price["rows"]?.arrayValue?.first?["verdict"] == "tooEarly")
        #expect(price["territories"]?.arrayValue == ["USA"])
    }

    @Test func aQueuedChangeIsWaiting() async throws {
        let outcome = try await read(.small, queued: [DebugOfferResults.queuedUSPrice])
        let changes = try #require(outcome.result["changes"]?.arrayValue)
        let queued = try #require(changes.first { $0["state"] == "waiting" })
        #expect(queued["rows"]?.arrayValue?.first?["verdict"] == "waiting")
    }

    @Test func aKeyThatCantReadSalesSaysSo() async throws {
        let outcome = try await read(.small, state: .keyCannotRead)
        #expect(outcome.result["state"] == "cantReadSales")
        #expect(outcome.result["note"]?.stringValue?.contains("Admin, Finance or Sales") == true)
        #expect(outcome.result["trials"] == .null)
    }

    @Test func noOfferIsEmpty() async throws {
        let outcome = try await read(.noOffer)
        #expect(outcome.result["state"] == "empty")
    }
}
#endif
