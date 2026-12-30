//
//  QueuedVersionTextsToolsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The next version while App Store Connect doesn't have it: Lumen
/// Journal's 2.0 (only 1.9 is live) and Lumen's 1.5 (App Information),
/// asked for with `propose_app_version`, are read from the version before
/// them and editable, and texts written for them wait tied to them in
/// Review & Push. Nobody has to ask for it first: the first text starts it
/// with the number after the live one. Another number is refused with what
/// to do.
@MainActor
@Suite("Texts for a queued version")
struct QueuedVersionTextsToolsTests {
    private let changes = ChangeQueue()
    private let store = FieldSuggestionStore()
    private let storeApp = StorePageContentFixtures.app
    private let lumen = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen", bundleID: "dev.example.info", sku: nil, primaryLocale: "en-US")

    private var versionChangeID: String { "appStoreVersion.app1.IOS" }

    private func context(_ contents: [StorePageContent] = [StorePageContentFixtures.liveOnly]) -> MCPToolContext {
        var information = SampleAppInformationServices()
        information.releaseState = SampleReleaseState(.notStarted)
        var workspace = MCPTestFixtures.workspace(
            apps: [storeApp, lumen],
            changes: changes,
            storePage: FakeStorePageServices(contents: contents),
            appInformation: information
        )
        workspace.suggestions = store
        return MCPToolContext(workspace: workspace, clientName: "Claude Code")
    }

    /// The same with "Suggest and edit drafts" on.
    private var applying: MCPToolContext {
        var context = context()
        context.editsDrafts = true
        return context
    }

    private func queue(_ number: String, for appID: StoreApp.ID = "app1") {
        let builder = NewAppVersionChangeBuilder(appID: appID)
        changes.upsert(builder.change(
            for: NewAppVersion(versionString: number, platform: "IOS"),
            showsPlatform: false,
            source: .assistant(client: "Claude Code")
        ))
    }

    private func message(of error: any Error) -> String {
        guard case let MCPToolError.notFound(message) = error else { return "\(error)" }
        return message
    }

    // MARK: - Reading

    @Test func aQueuedVersionIsReadAsTheOneBeingPrepared() async throws {
        queue("2.0")
        let outcome = try await GetListingTool().call(MCPToolArguments(["appId": "app1", "version": "2.0"]), in: context())
        let version = try #require(outcome.result["version"])
        #expect(version["versionString"] == "2.0")
        #expect(version["queued"] == true)
        #expect(version["editable"] == true)
        #expect(outcome.result["fields"]?["whatsNew"]?["editable"] == true)
        #expect(outcome.result["fields"]?["description"]?["editable"] == true)

        // It's the one shown without `version` too; the live 1.9 is named,
        // and takes only Promotional Text.
        let next = try await GetListingTool().call(MCPToolArguments(["appId": "app1"]), in: context())
        #expect(next.result["version"]?["versionString"] == "2.0")
        let live = try await GetListingTool().call(MCPToolArguments(["appId": "app1", "version": "1.9"]), in: context())
        #expect(live.result["version"]?["versionString"] == "1.9")
        #expect(live.result["fields"]?["whatsNew"]?["editable"] == false)
        #expect(live.result["fields"]?["promotionalText"]?["editable"] == true)
    }

    @Test func aNextVersionNobodyStartedCanBeReadWithoutStartingIt() async throws {
        let outcome = try await GetListingTool().call(MCPToolArguments(["appId": "app1"]), in: context())
        let version = try #require(outcome.result["version"])
        #expect(version["versionString"] == "1.10")
        #expect(version["state"] == "Not started")
        #expect(version["queued"] == false)
        #expect(outcome.result["fields"]?["description"]?["editable"] == true)
        #expect(changes.changes.isEmpty)
        #expect(changes.drafts.isEmpty)
    }

    @Test func itsAppReviewDetailsStartFromTheVersionBefore() async throws {
        queue("1.5", for: lumen.id)
        let live = try await GetAppInformationTool().call(MCPToolArguments(["appId": .string(lumen.id), "version": "1.3"]), in: context())
        let outcome = try await GetAppInformationTool().call(MCPToolArguments(["appId": .string(lumen.id), "version": "1.5"]), in: context())
        #expect(outcome.result["version"]?["versionString"] == "1.5")
        #expect(outcome.result["version"]?["queued"] == true)
        let notes = try #require(Self.field("notes", on: "review", in: outcome.result))
        #expect(notes["locked"] == false)
        #expect(notes["value"] == Self.field("notes", on: "review", in: live.result)?["value"])
        // App Review details can change at any time.
        #expect(Self.field("notes", on: "review", in: live.result)?["locked"] == false)
    }

    // MARK: - Writing

    @Test func aProposedTextWaitsTiedToTheVersion() async throws {
        queue("2.0")
        let arguments: [String: JSONValue] = [
            "appId": "app1", "version": "2.0", "locale": "en-US", "field": "whatsNew", "text": "Weekly reviews, now in widgets.",
        ]
        let outcome = try await ProposeListingTextTool().call(MCPToolArguments(arguments), in: context())
        #expect(outcome.result["status"] == "queued")
        let id = try #require(outcome.result["changeId"]?.stringValue)
        let change = try #require(changes.change(id: id))
        #expect(change.dependsOn == versionChangeID)
        #expect(change.section == .storePage)
        #expect(change.group == changes.change(id: versionChangeID)?.group)
        #expect(change.creation?.id == versionChangeID)
        // Checked when someone made the version by then, not in a new one.
        #expect(change.conflictCheck?.path.contains("{queuedVersion:IOS:2.0:localization:en-US}") == true)
        #expect(change.requests.first?.path == "/v1/appStoreVersionLocalizations/{queuedVersion:IOS:2.0:localization:en-US}")
        #expect(change.newValue == "Weekly reviews, now in widgets.")

        // Its row in Review & Push: the version, with the text below it.
        let creation = try #require(ReviewCreation.group(changes.changes).first)
        #expect(creation.title == "Create version 2.0")
        #expect(creation.changeIDs == [versionChangeID, id])
        #expect(creation.fields.map(\.newValue) == ["Weekly reviews, now in widgets."])
    }

    /// Without a version asked for, the first text brings its creation, and
    /// they leave the queue together.
    @Test func theFirstTextStartsTheNextVersion() async throws {
        let arguments: [String: JSONValue] = ["appId": "app1", "locale": "en-US", "field": "whatsNew", "text": "Weekly reviews, now in widgets."]
        let outcome = try await ProposeListingTextTool().call(MCPToolArguments(arguments), in: context())
        #expect(outcome.result["status"] == "queued")
        let id = try #require(outcome.result["changeId"]?.stringValue)
        #expect(changes.changes.count == 2)
        #expect(changes.changes.first?.id == versionChangeID)
        #expect(changes.changes.first?.title == "Version 1.10")
        #expect(changes.change(id: id)?.dependsOn == versionChangeID)
        #expect(changes.draft(for: "app1", platform: "IOS")?.isRequested == false)

        changes.discard(id: id)
        #expect(changes.changes.isEmpty)
    }

    /// Naming the version on the App Store writes its Promotional Text,
    /// which people see right after the push, and starts nothing.
    @Test func thePromotionalTextOfTheLiveVersionIsItsOwn() async throws {
        func propose(_ field: String, _ text: String) async throws -> JSONValue {
            let arguments: [String: JSONValue] = ["appId": "app1", "version": "1.9", "locale": "en-US", "field": .string(field), "text": .string(text)]
            return try await ProposeListingTextTool().call(MCPToolArguments(arguments), in: context()).result
        }
        let promotional = try await propose("promotionalText", "Reviews of your week, every Sunday.")
        #expect(promotional["status"] == "queued")
        #expect(changes.changes.count == 1)
        #expect(changes.changes.first?.requests.first?.path == "/v1/appStoreVersionLocalizations/vl19-en")
        #expect(changes.changes.first?.dependsOn == nil)
        #expect(try await propose("description", "New text.")["status"] == "refused")
        #expect(changes.changes.count == 1)
    }

    /// Name and subtitle can't change in the live app info: App Store
    /// Connect makes a new one with the version, and they wait for it.
    @Test func itsSubtitleGoesIntoTheAppInfoMadeWithIt() async throws {
        queue("2.0")
        let arguments: [String: JSONValue] = [
            "appId": "app1", "version": "2.0", "locale": "en-US", "field": "subtitle", "text": "Reflect every week",
        ]
        let outcome = try await ProposeListingTextTool().call(MCPToolArguments(arguments), in: context())
        #expect(outcome.result["status"] == "queued")
        let change = try #require(changes.changes.first { $0.id != versionChangeID })
        #expect(change.dependsOn == versionChangeID)
        #expect(change.creation?.id == versionChangeID)
        #expect(change.requests.first?.path == "/v1/appInfoLocalizations/{queuedVersion:IOS:2.0:appInfoLocalization:en-US}")
    }

    @Test func itsCategoryWaitsWithItToo() async throws {
        queue("1.5", for: lumen.id)
        let arguments: [String: JSONValue] = [
            "appId": .string(lumen.id), "version": "1.5",
            "apply": true,
            "items": [["area": "info", "page": "general", "field": "secondaryCategory", "value": "Productivity"]],
        ]
        let outcome = try await SuggestFieldsTool().call(MCPToolArguments(arguments), in: applying)
        let result = try #require(outcome.result["results"]?.arrayValue?.first)
        #expect(result["status"] == "applied")
        #expect(store.suggestions.isEmpty)
        let id = try #require(result["changeId"]?.stringValue)
        let change = try #require(changes.change(id: id))
        #expect(change.dependsOn == "appStoreVersion.\(lumen.id).IOS")
        #expect(change.requests.first?.path == "/v1/appInfos/{queuedVersion:IOS:1.5:appInfo}")
        #expect(change.conflictCheck?.path.contains("{queuedVersion:IOS:1.5:appInfo}") != false)
    }

    @Test func theRulesStillApply() async throws {
        queue("2.0")
        let arguments: [String: JSONValue] = [
            "appId": "app1", "version": "2.0", "locale": "en-US", "field": "whatsNew", "text": "Now free for everyone!",
        ]
        let outcome = try await ProposeListingTextTool().call(MCPToolArguments(arguments), in: context())
        #expect(outcome.result["status"] == "refused")
        #expect(changes.changes.count == 1)
    }

    @Test func appliedValuesForItAreQueuedWithIt() async throws {
        queue("1.5", for: lumen.id)
        let arguments: [String: JSONValue] = [
            "appId": .string(lumen.id),
            "version": "1.5",
            "apply": true,
            "items": [
                ["area": "info", "page": "review", "field": "notes", "value": "Sign in with the demo account; reminders are under Settings."],
            ],
        ]
        let outcome = try await SuggestFieldsTool().call(MCPToolArguments(arguments), in: applying)
        let result = try #require(outcome.result["results"]?.arrayValue?.first)
        #expect(result["status"] == "applied")
        #expect(result["note"]?.stringValue?.contains("Version 1.5 is queued in Review & Push") == true)
        #expect(store.suggestions.isEmpty)
        let id = try #require(result["changeId"]?.stringValue)
        let change = try #require(changes.change(id: id))
        #expect(change.dependsOn == "appStoreVersion.\(lumen.id).IOS")
        #expect(change.requests.first?.path == "/v1/appStoreReviewDetails/{queuedVersion:IOS:1.5:reviewDetail}")

        // Read back with the version, the notes are the ones queued.
        let read = try await GetAppInformationTool().call(MCPToolArguments(["appId": .string(lumen.id), "version": "1.5"]), in: context())
        #expect(Self.field("notes", on: "review", in: read.result)?["value"] == "Sign in with the demo account; reminders are under Settings.")
    }

    @Test func appliedStoreTextsForItAreQueuedToo() async throws {
        queue("2.0")
        let arguments: [String: JSONValue] = [
            "appId": "app1",
            "version": "2.0",
            "apply": true,
            "items": [["area": "store", "locale": "de-DE", "field": "whatsNew", "value": "Wöchentliche Rückblicke."]],
        ]
        let outcome = try await SuggestFieldsTool().call(MCPToolArguments(arguments), in: applying)
        #expect(outcome.result["results"]?.arrayValue?.first?["status"] == "applied")
        let text = try #require(changes.changes.first { $0.dependsOn == versionChangeID })
        #expect(text.requests.first?.path == "/v1/appStoreVersionLocalizations/{queuedVersion:IOS:2.0:localization:de-DE}")
        #expect(store.suggestions.isEmpty)
    }

    /// Before it's started, suggestions wait on the page like any other
    /// version's, and start nothing: the person's Accept does.
    @Test func suggestionsForANextVersionNobodyStartedStartNothing() async throws {
        let texts: [String: JSONValue] = [
            "appId": "app1",
            "items": [["area": "store", "locale": "de-DE", "field": "whatsNew", "value": "Wöchentliche Rückblicke."]],
        ]
        let information: [String: JSONValue] = [
            "appId": .string(lumen.id),
            "items": [["area": "info", "page": "review", "field": "notes", "value": "Sign in with the demo account; reminders are under Settings."]],
        ]
        for arguments in [texts, information] {
            let outcome = try await SuggestFieldsTool().call(MCPToolArguments(arguments), in: context())
            #expect(outcome.result["results"]?.arrayValue?.first?["status"] == "queued")
        }
        #expect(store.suggestions.count == 2)
        #expect(changes.changes.isEmpty)
        #expect(changes.drafts.isEmpty)
    }

    @Test func discardingTheVersionDiscardsItsTexts() async throws {
        queue("2.0")
        let arguments: [String: JSONValue] = [
            "appId": "app1", "version": "2.0", "locale": "en-US", "field": "whatsNew", "text": "Weekly reviews.",
        ]
        _ = try await ProposeListingTextTool().call(MCPToolArguments(arguments), in: context())
        #expect(changes.changes.count == 2)
        changes.discard(id: versionChangeID)
        #expect(changes.changes.isEmpty)
    }

    /// A tool that finds App Store Connect's own next version tells every
    /// page, and the one started here gives way to it.
    @Test func whatAToolReadsReachesEveryPage() async throws {
        let versions = StoreVersionStore(queue: changes)
        var before = context()
        before.workspace.versions = versions
        _ = try await GetListingTool().call(MCPToolArguments(["appId": "app1"]), in: before)
        versions.startNextVersion(for: "app1")
        #expect(versions.context(for: "app1")?.next.local?.versionString == "1.10")

        var after = context([StorePageContentFixtures.editable, StorePageContentFixtures.live])
        after.workspace.versions = versions
        _ = try await GetAppVersionsTool().call(MCPToolArguments(["appId": "app1"]), in: after)
        #expect(versions.context(for: "app1")?.next.apple?.versionString == "2.0")
        #expect(changes.drafts.isEmpty)
    }

    // MARK: - Refusals

    @Test func aVersionThatIsntQueuedSaysToProposeIt() async throws {
        do {
            _ = try await GetListingTool().call(MCPToolArguments(["appId": "app1", "version": "2.0"]), in: context())
            Issue.record("Expected a refusal")
        } catch {
            #expect(message(of: error) == "2.0 isn’t in App Store Connect or started in Atlas for Lumen Journal, whose next version is 1.10. "
                + "Leave the version out to write for 1.10, or propose 2.0 with propose_app_version first.")
        }
        let item: JSONValue = ["area": "store", "locale": "en-US", "field": "whatsNew", "value": "New"]
        let arguments: [String: JSONValue] = ["appId": "app1", "version": "2.0", "items": [item]]
        await #expect(throws: MCPToolError.self) { try await SuggestFieldsTool().call(MCPToolArguments(arguments), in: context()) }
        #expect(changes.changes.isEmpty)
    }

    @Test func anOlderVersionIsReadOnlyAndSaysWhichOneIsBeingPrepared() async throws {
        let editable = [StorePageContentFixtures.editable, StorePageContentFixtures.live]
        // Reading an older version is allowed (read-only, to see what a past release said).
        let older = try await GetListingTool().call(MCPToolArguments(["appId": "app1", "version": "1.9"]), in: context(editable))
        #expect(older.result["version"]?["versionString"] == "1.9")
        // Writing to it is refused with the version being prepared.
        let item: JSONValue = ["area": "store", "locale": "en-US", "field": "whatsNew", "value": "New"]
        let arguments: [String: JSONValue] = ["appId": "app1", "version": "1.9", "items": [item]]
        do {
            _ = try await SuggestFieldsTool().call(MCPToolArguments(arguments), in: context(editable))
            Issue.record("Expected a refusal")
        } catch {
            #expect(message(of: error).contains("version being prepared is 2.0, not 1.9"))
        }
        #expect(changes.changes.isEmpty)
    }

    // MARK: - Helpers

    /// A field of get_app_information's result.
    private static func field(_ name: String, on page: String, in result: JSONValue) -> JSONValue? {
        let pages = result["pages"]?.arrayValue ?? []
        return pages.first { $0["page"]?.stringValue == page }?["fields"]?[name]
    }
}
#endif
