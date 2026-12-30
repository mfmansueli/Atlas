//
//  GetKeywordFactsToolTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// `get_keyword_facts` (README-DS §25): counts, never Apple's order, and
/// nothing of Apple Ads' score. The search is canned.
@MainActor
@Suite("get_keyword_facts")
struct GetKeywordFactsToolTests {
    private let fixtures = WordsFixtures()

    private func call(_ arguments: [String: JSONValue] = [:]) async throws -> MCPToolOutcome {
        let workspace = MCPTestFixtures.workspace(apps: [StorePageContentFixtures.app], changes: fixtures.queue, storePage: fixtures.services)
        var arguments = arguments
        arguments["appId"] = "app1"
        return try await GetKeywordFactsTool().call(MCPToolArguments(arguments), in: MCPToolContext(workspace: workspace, clientName: "Claude Code"))
    }

    private func words(_ outcome: MCPToolOutcome) -> [JSONValue] {
        outcome.result["words"]?.arrayValue ?? []
    }

    @Test func everyKeywordComesWithWhatWasCounted() async throws {
        let outcome = try await call()
        #expect(!outcome.isError)
        #expect(outcome.result["locale"] == "en-US")
        #expect(outcome.result["country"] == "US")
        #expect(outcome.result["keywords"]?["text"] == "diary,mood,memories")
        #expect(outcome.result["keywords"]?["limit"] == ["max": 100, "unit": "characters"])
        #expect(words(outcome).map { $0["word"]?.stringValue } == ["diary", "mood", "memories"])
        let mood = try #require(words(outcome).dropFirst().first)
        #expect(mood["isKeyword"] == true)
        #expect(mood["status"] == "read")
        #expect(mood["apps"] == 2)
        #expect(mood["with1000Ratings"] == 1)
        #expect(mood["withWordInName"] == 1)
        #expect(mood["mostRatings"]?.arrayValue?.first?["name"] == "mood Diary")
        #expect(fixtures.queue.changes.isEmpty)
    }

    @Test func otherWordsCanBeReadBeforeSuggestingThem() async throws {
        let outcome = try await call(["words": ["prompts", "mood"], "country": "us"])
        #expect(words(outcome).map { $0["isKeyword"] } == [false, true])
        #expect(Set(fixtures.asked.words) == ["prompts", "mood"], "Asked side by side, in no order")
    }

    @Test func theChangeWaitingInAtlasIsRead() async throws {
        let page = await fixtures.page()
        page.addKeyword("prompts", in: .englishUS)
        let outcome = try await call()
        #expect(outcome.result["keywords"]?["text"] == "diary,mood,memories,prompts")
    }

    @Test func aPauseLeavesWordsWaiting() async throws {
        fixtures.services.storeSearch = StoreSearchFixtures.lookup { url in
            if StoreSearchFixtures.term(of: url) != "diary" { throw StoreRatingRefusal(statusCode: 429) }
            return StoreSearchFixtures.anyBody(for: url)
        }
        let outcome = try await call()
        #expect(words(outcome).map { $0["status"] } == ["read", "waiting", "waiting"])
        #expect(words(outcome).last?["apps"] == nil)

        fixtures.services.storeSearch = StoreSearchFixtures.lookup { _ in throw URLError(.timedOut) }
        #expect(try await words(call()).allSatisfy { $0["status"] == "failed" })
    }

    @Test func aCountryThatDoesntShowThePageAndTooManyWordsAreRefused() async throws {
        await #expect(throws: MCPToolError.self) { try await call(["country": "DE"]) }
        let many = (0...GetKeywordFactsTool.wordLimit).map { JSONValue.string("word\($0)") }
        await #expect(throws: MCPToolError.self) { try await call(["words": .array(many)]) }
        #expect(fixtures.asked.all.isEmpty)
    }

    /// Apple Ads' terms keep its results to the account's own people.
    @Test func thePopularityScoreIsntGiven() async throws {
        let outcome = try await call()
        let popularity = try #require(outcome.result["popularity"]?.stringValue)
        #expect(popularity.hasPrefix("Not given to assistants."))
        #expect(!popularity.contains { $0.isNumber })
        #expect(!words(outcome).contains { $0["popularity"] != nil || $0["score"] != nil })
    }

    @Test func itIsAReadTheInstructionsName() {
        let definition = GetKeywordFactsTool().definition
        #expect(definition.isReadOnly)
        #expect(MCPToolbox.standard.toolNames.contains("get_keyword_facts"))
        #expect(MCPEndpoint.instructions.contains("get_keyword_facts"))
        let banned = ["simply", "just", "easily", "seamlessly", "powerful", "leverage", "magic", "please", "successfully"]
        for word in banned {
            #expect(definition.description.range(of: "\\b\(word)\\b", options: .regularExpression) == nil, "“\(word)”")
        }
    }
}
