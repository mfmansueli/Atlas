//
//  AppTagsToolsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `get_app_tags`, `propose_app_tag` and `suggest_fields` on Lumen's
/// sample tags: proposals wait on their rows as suggestions, and none may
/// hide the last one or say how a tag performs.
@MainActor
@Suite("App Tags tools")
struct AppTagsToolsTests {
    private let changes = ChangeQueue()
    private let store = FieldSuggestionStore()
    private let lumen = DebugFixtures.AppID.lumen
    private let why = "Lumen has no meditations, so people who tap this tag won’t find what they expect."

    private func context(_ tags: [AppTag], editsDrafts: Bool = false, error: AppStoreConnectError? = nil) -> MCPToolContext {
        var services = SampleAppInformationServices()
        services.lumenTags = tags
        services.tagsError = error
        var workspace = MCPTestFixtures.workspace(changes: changes, appInformation: services)
        workspace.suggestions = store
        var context = MCPToolContext(workspace: workspace, clientName: "Claude Code")
        context.allowedProposals = Set(MCPProposalKind.allCases)
        context.editsDrafts = editsDrafts
        return context
    }

    private func read(_ tags: [AppTag] = SampleAppInformationContent.tags) async throws -> JSONValue {
        try await GetAppTagsTool().call(MCPToolArguments(["appId": .string(lumen)]), in: context(tags)).result
    }

    private func propose(
        _ tag: String, _ action: String = "hide", why: String? = nil, tags: [AppTag] = SampleAppInformationContent.tags, extra: [String: JSONValue] = [:]
    ) async throws -> JSONValue {
        let arguments: [String: JSONValue] = [
            "appId": .string(lumen), "tag": .string(tag), "action": .string(action), "why": .string(why ?? self.why),
            "evidence": [["kind": "code", "ref": "Lumen/Home.swift:18"]],
        ]
        return try await ProposeAppTagTool().call(MCPToolArguments(arguments.merging(extra) { $1 }), in: context(tags)).result
    }

    // MARK: - Reading

    @Test func theTagsWithWhatShowsAndWhatCanBeHidden() async throws {
        let result = try await read()
        #expect(result["shown"] == 5)
        #expect(result["storefront"] == "United States")
        let tags = try #require(result["tags"]?.arrayValue)
        #expect(tags.compactMap { $0["name"]?.stringValue } == SampleAppInformationContent.tags.map(\.name))
        #expect(tags.allSatisfy { $0["shown"] == true && $0["canHide"] == true && $0["queued"] == false })
    }

    @Test func theLastOneCantBeHidden() async throws {
        let tags = try #require(try await read(SampleAppInformationContent.oneShownTag)["tags"]?.arrayValue)
        #expect(tags.map { $0["canHide"] == true } == [false, false, false])
    }

    @Test func aQueuedChangeSaysWhatIsLive() async throws {
        try changes.upsert(#require(SampleAppInformationContent.hidesMeditation))
        let meditation = try #require(try await read()["tags"]?.arrayValue?.first)
        #expect(meditation["shown"] == false)
        #expect(meditation["live"] == true)
        #expect(meditation["queued"] == true)
    }

    // MARK: - Proposing

    @Test func aProposalWaitsOnItsTagsRow() async throws {
        let result = try await propose("meditation", extra: ["details": "No audio session anywhere in the project.", "confidence": 3])
        #expect(result["status"] == "queued")
        #expect(result["tag"] == "Meditation")
        let suggestion = try #require(store.all(for: lumen).first)
        #expect(suggestion.target == AppInformationSuggestionSlot.appTag("Meditation").target)
        #expect(suggestion.value == AppInformationSuggestionSlot.hidden)
        #expect(suggestion.reason == why)
        #expect(suggestion.evidence == [SuggestionEvidence(kind: "code", ref: "Lumen/Home.swift:18")])
        #expect(suggestion.layers?.details == "No audio session anywhere in the project.")
        #expect(changes.changes.isEmpty, "The person accepts it first")

        let open = try await read()["suggestions"]?.arrayValue
        #expect(open?.count == 1)
    }

    @Test func showingAHiddenOneIsAProposalToo() async throws {
        let result = try await propose("Mood Tracking", "show", why: "Lumen charts moods since 1.2.", tags: SampleAppInformationContent.oneShownTag)
        #expect(result["status"] == "queued")
        #expect(store.all(for: lumen).first?.value == AppInformationSuggestionSlot.shown)
    }

    @Test func whatItAlreadyIsIsUnchanged() async throws {
        #expect(try await propose("Meditation", "show")["status"] == "unchanged")
        #expect(store.all(for: lumen).isEmpty)
    }

    @Test func theLastOneShownIsRefused() async throws {
        let result = try await propose("Journaling", tags: SampleAppInformationContent.oneShownTag)
        #expect(result["status"] == "refused")
        #expect(result["code"] == "invalid_value")
        #expect(store.all(for: lumen).isEmpty)
    }

    /// Each one alone would be fine: together they'd leave none.
    @Test func proposalsTogetherNeverHideThemAll() async throws {
        let names = SampleAppInformationContent.tags.map(\.name)
        for name in names.dropLast() {
            #expect(try await propose(name)["status"] == "queued", "\(name)")
        }
        #expect(try await propose(#require(names.last))["status"] == "refused")
        #expect(store.open(for: lumen).count == names.count - 1)
    }

    @Test func aReasonAboutPerformanceIsRefused() async throws {
        let result = try await propose("Meditation", why: "It gets fewer downloads than the others.")
        #expect(result["status"] == "refused")
        #expect(result["reason"]?.stringValue?.contains("no data on how a tag performs") == true)
        let details = try await propose("Meditation", extra: ["details": "Its impressions fell in October."])
        #expect(details["status"] == "refused")
    }

    @Test func aTagAppleDidntMakeIsRefusedWithTheOnesItDid() async throws {
        let result = try await propose("Sleep")
        #expect(result["code"] == "unknown_field")
        #expect(result["reason"]?.stringValue?.contains("Meditation") == true)
    }

    // MARK: - suggest_fields

    @Test func suggestFieldsHoldsTheSameRules() async throws {
        let items: JSONValue = [
            ["area": "info", "page": "appTags", "field": "Meditation", "value": "hidden", "reason": "Lumen has no meditations."],
            ["area": "info", "page": "appTags", "field": "Journaling", "value": "hidden", "reason": "It ranks below the others."],
        ]
        let arguments: [String: JSONValue] = ["appId": .string(lumen), "items": items]
        let context = context(SampleAppInformationContent.tags)
        let results = try await SuggestFieldsTool().call(MCPToolArguments(arguments), in: context).result["results"]?.arrayValue
        #expect(results?.map { $0["status"] } == ["queued", "refused"])
    }

    /// "Suggest and edit drafts": applied values are held to the rule too.
    @Test func appliedHidesLeaveOneShown() async throws {
        let items = SampleAppInformationContent.tags.map { tag -> JSONValue in
            ["area": "info", "page": "appTags", "field": .string(tag.name), "value": "hidden", "reason": "Lumen has none of it."]
        }
        let arguments: [String: JSONValue] = ["appId": .string(lumen), "items": .array(items), "apply": true]
        let context = context(SampleAppInformationContent.tags, editsDrafts: true)
        let results = try await SuggestFieldsTool().call(MCPToolArguments(arguments), in: context).result["results"]?.arrayValue
        #expect(results?.map { $0["status"] } == ["applied", "applied", "applied", "applied", "refused"])
        #expect(changes.changes.count == 4)
        #expect(changes.changes.allSatisfy { !$0.isBlocked })
    }

    // MARK: - Where it's said

    @Test func theToolsAreListedAndSayTheRules() {
        let names = MCPToolbox.standard.tools.map(\.definition.name)
        #expect(names.contains("get_app_tags"))
        #expect(names.contains("propose_app_tag"))
        #expect(MCPEndpoint.instructions.contains("propose_app_tag"))
        #expect(ProposeAppTagTool().definition.description.contains("Never say when a change shows"))
        let prompt = MCPPrompt.suggestAll.message(app: "Lumen")["messages"]?.arrayValue?.first?["content"]?["text"]?.stringValue
        #expect(prompt?.contains(MCPPrompt.appTagsStep) == true)
    }

    @Test func aReadThatFailsSaysSo() async {
        await #expect(throws: MCPToolError.self) {
            try await GetAppTagsTool().call(MCPToolArguments(["appId": .string(lumen)]), in: context([], error: .server(statusCode: 500, detail: nil)))
        }
    }
}
#endif
