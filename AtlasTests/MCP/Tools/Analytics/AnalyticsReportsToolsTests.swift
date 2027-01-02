//
//  AnalyticsReportsToolsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `get_analytics_retention`, `get_analytics_subscribers`,
/// `get_analytics_crashes`, `get_analytics_after_download`,
/// `get_analytics_web_preview` and `get_analytics_purchases` against the sample account's reports.
@MainActor
@Suite("Analytics MCP tools · Apple's newer reports")
struct AnalyticsReportsToolsTests {
    private let store = SampleAnalyticsData.store()

    private func call(_ tool: some MCPTool, _ arguments: [String: JSONValue]) async throws -> MCPToolOutcome {
        // The sample account's Parcel Pal and Quiet Timer too: the reports
        // below are theirs.
        let sample = DebugFixtures.apps.filter { [DebugFixtures.AppID.parcel, DebugFixtures.AppID.quiet].contains($0.id) }
        let workspace = MCPTestFixtures.workspace(apps: MCPTestFixtures.apps + sample)
        return try await tool.call(MCPToolArguments(arguments), in: MCPToolContext(workspace: workspace, clientName: "Claude Code"))
    }

    @Test func theToolsAreInTheToolboxAndFree() {
        let names: Set = [
            "get_analytics_retention", "get_analytics_subscribers", "get_analytics_crashes", "get_analytics_after_download",
            "get_analytics_web_preview", "get_analytics_purchases",
        ]
        #expect(MCPToolbox.standard.toolNames.isSuperset(of: names))
        #expect(names.allSatisfy { ProAssistantGate.refusal(forTool: $0, isPro: false) == nil })
    }

    @Test func retentionHasTheSaveRateAndEachMessage() async throws {
        let result = try await call(GetAnalyticsRetentionTool(store: store), ["appId": "Lumen Journal"]).result
        #expect(result["openedCancelScreen"] == .int(412))
        #expect(result["stayed"] == .int(94))
        #expect(result["report"]?["status"] == "ready")
        #expect(result["report"]?["sample"] == .bool(false))
        let messages = try #require(result["messages"]?.arrayValue)
        #expect(messages.last?["isNoMessage"] == .bool(true))
        #expect(messages.first?["againstNoMessage"]?.stringValue?.hasPrefix("higher") == true)
    }

    @Test func retentionWithFewPeopleIsTooFewToTell() async throws {
        let result = try await call(GetAnalyticsRetentionTool(store: store), ["appId": "Quiet Timer"]).result
        #expect(result["saveRate"]?["status"] == "tooFewToTell")
    }

    @Test func aReportSentEmptySaysSo() async {
        await #expect(throws: MCPToolError.self) {
            _ = try await call(GetAnalyticsRetentionTool(store: store), ["appId": "Parcel Pal"])
        }
    }

    @Test func subscribersHaveBillingOffersAndPages() async throws {
        let result = try await call(GetAnalyticsSubscribersTool(store: store), ["appId": "Lumen Journal"]).result
        #expect(result["billing"]?["couldNotBeCharged"] == .int(83))
        #expect(result["billing"]?["recovered"] == .int(29))
        #expect(result["billing"]?["lost"] == .int(54))
        #expect(result["billing"]?["billingGracePeriod"]?["on"] == .bool(false))
        let offers = try #require(result["offers"]?.arrayValue)
        #expect(offers.contains { $0["name"] == "PODCAST30" && $0["rate"]?["againstAverage"] == "worse" })
        let pages = try #require(result["byProductPage"]?.arrayValue).compactMap { $0["name"]?.stringValue }
        #expect(pages.contains("Mood tracking"))
    }

    @Test func crashesCompareTheNewestVersionWithTheOneBefore() async throws {
        let result = try await call(GetAnalyticsCrashesTool(store: store), ["appId": "Lumen Journal"]).result
        #expect(result["latest"]?["version"] == "1.4")
        #expect(result["previous"]?["version"] == "1.3")
        #expect(result["againstPrevious"]?.stringValue?.hasPrefix("higher") == true)
        #expect(result["reports"]?.arrayValue?.first?["sample"] == .bool(true))
    }

    @Test func afterTheDownloadSplitsByPage() async throws {
        let result = try await call(GetAnalyticsAfterDownloadTool(store: store), ["appId": "Lumen Journal", "days": 28]).result
        #expect(result["all"]?["installs"] == .int(3100))
        let pages = try #require(result["byProductPage"]?.arrayValue)
        let mood = try #require(pages.first { $0["name"] == "Mood tracking" })
        #expect(mood["numbers"]?["deletions"] == .int(100))
    }

    // MARK: - by

    @Test func retentionBreaksDownBySubscriptionWithTheVerdictComputed() async throws {
        let result = try await call(GetAnalyticsRetentionTool(store: store), ["appId": "Lumen Journal", "by": "subscription"]).result
        #expect(result["by"] == "subscription")
        let rows = try #require(result["rows"]?.arrayValue)
        #expect(!rows.isEmpty)
        // The rows add up to the whole app.
        #expect(rows.compactMap { $0["opened"]?.intValue }.reduce(0, +) == 412)
        #expect(rows.allSatisfy { $0["saveRate"]?["status"] != nil })
        #expect(rows.allSatisfy { $0["messageAgainstNoMessage"] != nil })
        // The whole app's numbers stay.
        #expect(result["openedCancelScreen"] == .int(412))
    }

    @Test func retentionByMessageTypeHasNoMessageAgainstItself() async throws {
        let result = try await call(GetAnalyticsRetentionTool(store: store), ["appId": "Lumen Journal", "by": "messageType"]).result
        let rows = try #require(result["rows"]?.arrayValue)
        #expect(rows.allSatisfy { $0["messageAgainstNoMessage"] == nil })
    }

    @Test func subscribersByOneSplitReplaceTheDefaultLists() async throws {
        let result = try await call(GetAnalyticsSubscribersTool(store: store), ["appId": "Lumen Journal", "by": "campaign"]).result
        #expect(result["by"] == "campaign")
        #expect(result["byProductPage"] == nil)
        let names = try #require(result["rows"]?.arrayValue).compactMap { $0["name"]?.stringValue }
        let defaults = try await call(GetAnalyticsSubscribersTool(store: store), ["appId": "Lumen Journal"]).result
        #expect(names == defaults["byCampaign"]?.arrayValue?.compactMap { $0["name"]?.stringValue })
    }

    @Test func afterTheDownloadSplitsByTerritory() async throws {
        let result = try await call(GetAnalyticsAfterDownloadTool(store: store), ["appId": "Lumen Journal", "by": "territory"]).result
        #expect(result["by"] == "territory")
        #expect(result["byAppVersion"] == nil)
        let rows = try #require(result["rows"]?.arrayValue)
        #expect(rows.contains { $0["name"] == "US" })
    }

    @Test func aBreakdownTheToolDoesntHaveIsRefused() async {
        await #expect(throws: MCPToolError.self) {
            _ = try await call(GetAnalyticsRetentionTool(store: store), ["appId": "Lumen Journal", "by": "campaign"])
        }
        await #expect(throws: MCPToolError.self) {
            _ = try await call(GetAnalyticsAfterDownloadTool(store: store), ["appId": "Lumen Journal", "by": "subscription"])
        }
    }

    @Test func eachToolSaysWhatItBreaksDownBy() {
        for tool in [GetAnalyticsRetentionTool().definition, GetAnalyticsSubscribersTool().definition, GetAnalyticsAfterDownloadTool().definition] {
            #expect(tool.inputSchema["properties"]?["by"] != nil)
            #expect(tool.description.contains("`by`"))
        }
        #expect(AnalyticsMCPBreakdown.list(["territory", "device", "offer"]) == "territory, device or offer")
        #expect(AnalyticsMCPBreakdown.list(["device"]) == "device")
    }

    @Test func theWebPreviewCountsViewsAndTaps() async throws {
        let result = try await call(GetAnalyticsWebPreviewTool(store: store), ["appId": "Lumen Journal"]).result
        #expect(result["pageViews"] == .int(1840))
        #expect(result["taps"] == .int(305))
    }

    /// Off the screen, still here: with what they count.
    @Test func theNumbersTakenOffTheScreenSayWhatTheyCount() async throws {
        let result = try await call(GetAnalyticsAfterDownloadTool(store: store), ["appId": "Lumen Journal"]).result
        #expect(result["all"]?["installs"] == .int(3100))
        #expect(result["all"]?["widgetDevices"] == .int(62))
        let after = GetAnalyticsAfterDownloadTool().definition.description
        #expect(after.contains("`installs`") && after.contains("`widgetDevices`"))
        let web = GetAnalyticsWebPreviewTool().definition.description
        #expect(web.contains("`pageViews`") && web.contains("`taps`") && web.contains("not people"))
    }

    @Test func subscribersSayHowManyTurnedRenewalOff() async throws {
        let result = try await call(GetAnalyticsSubscribersTool(store: store), ["appId": "Lumen Journal"]).result
        #expect(result["renewalOff"]?["count"] == .int(184))
        #expect(result["renewalOff"]?["activeSubscribers"] == .int(1240))
        #expect(result["notes"]?.arrayValue?.first?.stringValue?.contains("under 5 people") == true)
    }

    /// Too few people a day: Apple's month, named, and not the 28 days.
    @Test func referrersOfAQuietAppAreApplesMonth() async throws {
        let store = SampleAnalyticsData.store()
        store.load(
            appID: DebugFixtures.AppID.quiet, record: AnalyticsAppRecord(askedOn: SampleAnalyticsData.today, lastChecked: SampleAnalyticsData.today),
            archive: SampleAnalyticsData.archive(days: 120, impressions: 13.6, views: 0.75, downloads: 0.14, seed: 9),
            reports: SampleReportsData.quiet, periods: DebugPeriodsData.october
        )
        let result = try await call(GetAnalyticsBreakdownTool(store: store), ["appId": "Quiet Timer", "by": "referrer"]).result
        #expect(result["periodFile"] == "October")
        #expect(result["period"]?["through"] == "2026-10-31")
        #expect(result["period"]?["days"] == .int(31))
        #expect(result["rows"]?.arrayValue?.contains { $0["name"] == "reddit.com" && $0["pageViews"] == .int(31) } == true)
        let countries = try await call(GetAnalyticsBreakdownTool(store: store), ["appId": "Quiet Timer"]).result
        #expect(countries["periodFile"] == .null)
        #expect(countries["period"]?["days"] == .int(28))
    }

    /// Days an older Atlas read from the Detailed files alone.
    @Test func daysThatLeavePeopleOutAreNamed() async throws {
        let store = SampleAnalyticsData.store()
        var reports = SampleReportsData.lumen
        reports.reader = nil
        reports.detailed = nil
        reports.processed = reports.processed.filter { !$0.key.contains("detailed") }
        reports.rereadForNewerReader()
        store.load(
            appID: DebugFixtures.AppID.lumen, record: AnalyticsAppRecord(askedOn: SampleAnalyticsData.today, lastChecked: SampleAnalyticsData.today),
            archive: SampleAnalyticsData.lumenArchive, reports: reports
        )
        let result = try await call(GetAnalyticsAfterDownloadTool(store: store), ["appId": "Lumen Journal"]).result
        #expect(result["reports"]?.arrayValue?.first?["partialDays"] != nil)
        let full = try await call(GetAnalyticsAfterDownloadTool(store: self.store), ["appId": "Lumen Journal"]).result
        #expect(full["reports"]?.arrayValue?.first?["partialDays"] == nil)
    }

    @Test func oneTimePurchasesNeedAReportWithRows() async {
        await #expect(throws: MCPToolError.self) {
            _ = try await call(GetAnalyticsPurchasesTool(store: store), ["appId": "Lumen Journal"])
        }
    }

    @Test func addFindingKeepsWhatItRead() async throws {
        let tool = AddFindingTool(store: store)
        _ = try await call(tool, [
            "appId": "Lumen Journal", "area": "stability", "title": "1.4 crashes on iPad when opening an entry.",
            "why": "The crash rate tripled after 1.4.", "howSure": "26 crashes in 6,100 sessions against 20 in 15,400.", "read": ["get_analytics_crashes"],
        ])
        let finding = store.findings(for: DebugFixtures.AppID.lumen).fromAssistants.first { $0.area == .stability }
        #expect(finding?.read == ["get_analytics_crashes"])
    }
}
#endif
