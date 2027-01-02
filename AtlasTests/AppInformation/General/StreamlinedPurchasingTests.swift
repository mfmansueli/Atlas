//
//  StreamlinedPurchasingTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Streamlined purchasing: one attribute of the app, on until someone turns
/// it off, as a switch in General and a field over MCP.
@MainActor
@Suite("Streamlined purchasing")
struct StreamlinedPurchasingTests {
    private typealias Support = AppInformationTestSupport
    private let builder = AppInformationTestSupport.builder
    private let queue = ChangeQueue()
    private let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")

    @Test func turningItOffWritesTheApp() throws {
        let change = try #require(builder.streamlinedPurchasingChange(from: true, to: false))
        #expect(change.requests.map(\.method) == [.patch])
        #expect(change.requests.map(\.path) == ["/v1/apps/\(Support.appID)"])
        #expect(Support.attributes(change.requests.first)["streamlinedPurchasingEnabled"] as? Bool == false)
        #expect(Support.attributes(change.restoreRequests.first)["streamlinedPurchasingEnabled"] as? Bool == true)
        #expect(change.conflictCheck?.path.contains("streamlinedPurchasingEnabled") == true)
        #expect(change.conflictCheck?.expected == "1")
        #expect(change.newValue != change.oldValue)
        #expect(builder.general(GeneralValues(), with: [change]).streamlinedPurchasing == false)
    }

    @Test func notSaidIsOn() {
        #expect(GeneralValues().usesStreamlinedPurchasing)
        #expect(builder.streamlinedPurchasingChange(from: nil, to: true) == nil)
        #expect(builder.streamlinedPurchasingChange(from: nil, to: false)?.conflictCheck?.expected == nil)
    }

    @Test func theSwitchQueuesAndTakesBack() async {
        let model = AppInformationViewModel(app: app, services: SampleAppInformationServices(), queue: queue)
        await model.load()
        #expect(model.general?.usesStreamlinedPurchasing == true)
        #expect(model.showsStreamlinedPurchasing)
        model.setStreamlinedPurchasing(false)
        #expect(model.general?.usesStreamlinedPurchasing == false)
        #expect(queue.changes.count == 1)
        model.setStreamlinedPurchasing(true)
        #expect(queue.changes.isEmpty)
    }

    @Test func anAssistantReadsAndSuggestsIt() async throws {
        let store = FieldSuggestionStore()
        var workspace = MCPTestFixtures.workspace(
            apps: [app], changes: queue, storePage: FakeStorePageServices(), appInformation: SampleAppInformationServices()
        )
        workspace.suggestions = store
        let context = MCPToolContext(workspace: workspace, clientName: "Claude Code")
        let read = try await GetAppInformationTool().call(MCPToolArguments(["appId": .string(app.id)]), in: context).result
        let general = read["pages"]?.arrayValue?.first { $0["page"] == "general" }
        #expect(general?["fields"]?["streamlinedPurchasingEnabled"]?["value"] == "yes")

        let item: (JSONValue) -> JSONValue = { value in
            ["area": "info", "page": "general", "field": "streamlinedPurchasingEnabled", "value": value, "reason": "1.3 handles PurchaseIntent."]
        }
        let outcome = try await SuggestFieldsTool().call(
            MCPToolArguments(["appId": .string(app.id), "items": [item("No"), item("sometimes")]]), in: context
        )
        let results = try #require(outcome.result["results"]?.arrayValue)
        #expect(results.last?["status"] == "refused")
        let suggestion = store.all(for: app.id).first { $0.target == .appInformation(.streamlinedPurchasing) }
        #expect(suggestion?.value == "no")
    }

    /// The writer behind Accept makes the same change as the switch.
    @Test func acceptingWritesTheSameChange() async throws {
        let content = try await SampleAppInformationServices().content(for: app, versionID: nil)
        let values = AppInformationSuggestionWriter.Values(
            content: content, general: content.general, review: content.review, builder: AppInformationChangeBuilder(appID: app.id, ids: content.ids)
        )
        let written = AppInformationSuggestionWriter.change(.streamlinedPurchasing, to: "no", in: values, source: .you)
        #expect(written?.change?.requests.first?.path == "/v1/apps/\(app.id)")
        #expect(AppInformationSuggestionField.streamlinedPurchasing.normalized("False") == "no")
        #expect(AppInformationSuggestionField.streamlinedPurchasing.page == .general)
        #expect(!AppInformationSuggestionField.streamlinedPurchasing.isVersionLevel)
    }
}
#endif
