//
//  VersionWithAppleToolsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// While Apple has 2.0, every tool that reads or writes its texts says so
/// and what the person can do; Promotional Text of the App Store's 1.9
/// still goes.
@MainActor
@Suite("MCP while Apple has the version")
struct VersionWithAppleToolsTests {
    private let changes = ChangeQueue()
    private let store = FieldSuggestionStore()
    private let reason = "Apple has version 2.0. To change it, cancel the submission first."

    private func context(_ state: ListingVersionState = .inReview) -> MCPToolContext {
        let next = StorePageVersion(id: "v2", listingVersion: ListingVersion("2.0", state: state), platform: "IOS")
        var editable = StorePageContentFixtures.content(version: next, ids: StorePageContentFixtures.ids)
        editable.versions = [next, StorePageContentFixtures.liveVersion]
        var live = StorePageContentFixtures.live
        live.versions = editable.versions
        var workspace = MCPTestFixtures.workspace(
            apps: [StorePageContentFixtures.app], changes: changes, storePage: FakeStorePageServices(contents: [editable, live])
        )
        workspace.suggestions = store
        return MCPToolContext(workspace: workspace, clientName: "Claude Code")
    }

    @Test func getListingSaysWhyAndWhatToDo() async throws {
        let version = try #require(try await GetListingTool().call(MCPToolArguments(["appId": "app1"]), in: context()).result["version"])
        #expect(version["versionString"] == "2.0")
        #expect(version["editable"] == false)
        #expect(version["note"] == .string(reason))
        let prepared = try await GetListingTool().call(MCPToolArguments(["appId": "app1"]), in: context(.prepareForSubmission))
        #expect(prepared.result["version"]?["note"] == nil)
    }

    @Test func getAppVersionsSaysItToo() async throws {
        let result = try await GetAppVersionsTool().call(MCPToolArguments(["appId": "app1"]), in: context()).result
        #expect("\(result)".contains(reason))
    }

    @Test func aProposedTextIsRefusedWithTheReason() async throws {
        let arguments: [String: JSONValue] = ["appId": "app1", "locale": "en-US", "field": "description", "text": "Write a line a day."]
        let result = try await ProposeListingTextTool().call(MCPToolArguments(arguments), in: context()).result
        #expect(result["status"] == "refused")
        #expect(result["reason"] == .string(reason))
        #expect(changes.changes.isEmpty)
    }

    @Test func theAppStoresPromotionalTextStillGoes() async throws {
        let arguments: [String: JSONValue] = [
            "appId": "app1", "version": "1.9", "locale": "en-US", "field": "promotionalText", "text": "Weekly reviews, now in widgets.",
        ]
        let result = try await ProposeListingTextTool().call(MCPToolArguments(arguments), in: context()).result
        #expect(result["status"] == "queued")
        let change = try #require(changes.changes.first)
        #expect(change.group == "Store Page · English (U.S.) · On the App Store")
        #expect(change.dependsOn == nil)
        #expect(!change.isBlocked)
    }

    @Test func aSuggestionIsRefusedAsLocked() async throws {
        let arguments: [String: JSONValue] = [
            "appId": "app1",
            "items": [["area": "store", "locale": "en-US", "field": "keywords", "value": "diary,mood", "reason": "People search for it."]],
        ]
        let result = try await SuggestFieldsTool().call(MCPToolArguments(arguments), in: context()).result
        let item = try #require(result["results"]?.arrayValue?.first)
        #expect(item["code"] == "locked")
        #expect(item["reason"] == .string(reason))
        #expect(store.suggestions.isEmpty)
    }

    @Test func translatingHasNothingToDoAndSaysWhy() async throws {
        let arguments: [String: JSONValue] = ["appId": "app1", "locales": ["de-DE"], "fields": ["keywords"]]
        let result = try await BeginTranslationTool().call(MCPToolArguments(arguments), in: context()).result
        #expect(result["run"] == .null)
        #expect(result["note"] == .string(reason))
    }
}
