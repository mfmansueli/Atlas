//
//  AddFindingEvidenceTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// add_finding's checks: structured evidence counted again from the stored
/// dataset (refused when it doesn't match), how sure set from the stored
/// counts, Not very sure by default, and the app area for a fix in the
/// app's own code.
@MainActor
@Suite("Analytics MCP · checking a finding's evidence")
struct AddFindingEvidenceTests {
    private typealias Data = AnalyticsTestData
    private let store = DebugAnalyticsData.store()

    private func call(_ tool: some MCPTool, _ arguments: [String: JSONValue]) async throws -> MCPToolOutcome {
        try await tool.call(MCPToolArguments(arguments), in: MCPToolContext(workspace: MCPTestFixtures.workspace(), clientName: "Claude Code"))
    }

    private var base: [String: JSONValue] {
        ["appId": "Lumen Journal", "title": "Germany opens the page less", "why": "Fewer views per impression than the rest.", "area": "storePage"]
    }

    // MARK: - Counting again

    /// Brazil: search shows the page 4 times in 200; App Referrer's views
    /// have no impressions, so all of Brazil reads 10 of 200.
    private var brazil: AnalyticsDataset {
        AnalyticsDataset(
            appID: Data.appID, appName: "Lumen",
            engagement: [
                Data.fact(back: 5, territory: "BR", impressions: 200, views: 4),
                Data.fact(back: 5, territory: "BR", source: "App Referrer", views: 6),
                Data.fact(back: 5, territory: "US", impressions: 900, views: 40),
            ]
        )
    }

    private func evidence(_ count: Int, of total: Int, source: String? = "search") -> FindingEvidence {
        FindingEvidence(metric: .viewRate, count: count, total: total, territory: "BR", source: source.map(FindingEvidence.sourceName))
    }

    @Test func aCountThatIncludesAnotherSourceIsCaught() {
        let recount = FindingRecount.make(evidence(10, of: 197), in: brazil)
        #expect(recount.storedCount == 4)
        #expect(recount.storedTotal == 200)
        #expect(recount.problems.count == 1)
        #expect(recount.problems.first?.contains("Atlas counts 4 page views of 200 impressions, you gave 10 of 197") == true)
        // All of Brazil is where the 10 came from.
        #expect(FindingRecount.make(evidence(10, of: 197, source: nil), in: brazil).problems.isEmpty)
    }

    @Test func aSmallDriftFromLateDataStillMatches() {
        // 197 against 200: a day still arriving moved it.
        let recount = FindingRecount.make(evidence(4, of: 197), in: brazil)
        #expect(recount.problems.isEmpty)
        #expect(FindingRecount.tolerance(200) == 10)
        #expect(FindingRecount.tolerance(4) == 2)
        // 4 of 200 is too few to tell: one bar.
        #expect(recount.bars == 1)
    }

    @Test func slicesAppleCantAnswerAreRefused() {
        var trials = FindingEvidence(metric: .trialRate, count: 3, total: 40, source: "App Store Search")
        #expect(FindingRecount.make(trials, in: brazil).problems.first?.contains("doesn't link") == true)
        trials.source = nil
        trials.page = "Prompts"
        #expect(FindingRecount.make(trials, in: brazil).problems.isEmpty == false)
        let byPageAndCountry = FindingEvidence(metric: .pageViews, count: 3, territory: "BR", page: "Prompts")
        #expect(FindingRecount.make(byPageAndCountry, in: brazil).problems.first?.contains("no territories") == true)
        let nowhere = FindingEvidence(metric: .impressions, count: 3, territory: "ZZ")
        #expect(FindingRecount.make(nowhere, in: brazil).problems.first?.contains("ZZ") == true)
    }

    @Test func aProductPageIsCountedFromTheDetailedReport() {
        var dataset = brazil
        var page = Data.fact(back: 5, territory: "", source: "App Store Search", device: "", impressions: 80, views: 12)
        page.page = "Prompts"
        dataset.pages = [page]
        let evidence = FindingEvidence(metric: .viewRate, count: 12, total: 80, page: "prompts")
        let recount = FindingRecount.make(evidence, in: dataset)
        #expect(recount.problems.isEmpty)
        #expect(recount.storedCount == 12)
    }

    @Test func theEvidenceArgumentIsRead() throws {
        let arguments = MCPToolArguments([
            "evidence": [["metric": "viewRate", "count": 10, "total": 197, "territory": "br", "source": "search", "days": 7]],
        ])
        let parsed = try FindingEvidence.parse(arguments)
        #expect(parsed == [FindingEvidence(metric: .viewRate, count: 10, total: 197, territory: "BR", source: "App Store Search", days: 7)])
        // One object counts as a list of one.
        #expect(try FindingEvidence.parse(MCPToolArguments(["evidence": ["metric": "downloads", "count": 4]])).count == 1)
        #expect(throws: MCPToolError.self) { try FindingEvidence.parse(MCPToolArguments(["evidence": [["metric": "views", "count": 1]]])) }
        #expect(throws: MCPToolError.self) { try FindingEvidence.parse(MCPToolArguments(["evidence": [["metric": "viewRate", "count": 1]]])) }
        #expect(throws: MCPToolError.self) {
            try FindingEvidence.parse(MCPToolArguments(["evidence": [["metric": "downloads", "count": 1, "days": 30]]]))
        }
        #expect(try FindingEvidence.parse(MCPToolArguments()).isEmpty)
    }

    // MARK: - Through the tool

    @Test func matchingEvidenceIsAddedWithHowSureFromTheStoredCounts() async throws {
        let breakdown = try await call(GetAnalyticsBreakdownTool(store: store), ["appId": "Lumen Journal"]).result
        let germany = try #require(breakdown["rows"]?.arrayValue?.first { $0["id"] == "DE" })
        let views = try #require(germany["pageViews"]?.intValue)
        let impressions = try #require(germany["impressions"]?.intValue)
        var arguments = base
        arguments["evidence"] = [["metric": "viewRate", "count": .int(views), "total": .int(impressions), "territory": "DE"]]
        arguments["sureness"] = "sure"
        arguments["id"] = "cc.evidence"
        let outcome = try await call(AddFindingTool(store: store), arguments)
        #expect(outcome.result["status"] == "added")
        #expect(outcome.result["checked"]?.arrayValue?.first?["matches"] == .bool(true))
        let finding = try #require(store.findings(for: DebugFixtures.AppID.lumen).fromAssistants.first { $0.id == "cc.evidence" })
        // howSure left out: the checked counts say it.
        #expect(finding.surenessDetail.contains("in DE"))
        let app = try await MCPTestFixtures.workspace().app(matching: "Lumen Journal")
        let dataset = store.dataset(for: app, sellsSubscriptions: true)
        let recount = FindingRecount.make(FindingEvidence(metric: .viewRate, count: views, total: impressions, territory: "DE"), in: dataset)
        let earned = try #require(recount.bars)
        #expect(finding.sureness == HowSure(rawValue: earned)?.word)
    }

    @Test func evidenceThatDoesntMatchIsRefusedWithTheReasons() async throws {
        var arguments = base
        arguments["evidence"] = [["metric": "pageViews", "count": 1, "territory": "DE"]]
        arguments["id"] = "cc.wrong"
        let outcome = try await call(AddFindingTool(store: store), arguments)
        #expect(outcome.result["status"] == "refused")
        #expect(outcome.result["reasons"]?.arrayValue?.isEmpty == false)
        #expect(outcome.result["checked"]?.arrayValue?.first?["matches"] == .bool(false))
        #expect(outcome.logLines.first?.outcome == .refused)
        #expect(!store.findings(for: DebugFixtures.AppID.lumen).fromAssistants.contains { $0.id == "cc.wrong" })
    }

    @Test func withoutEvidenceOrSurenessItsNotVerySure() async throws {
        var arguments = base
        arguments["howSure"] = "552 page views from 12,900 impressions."
        arguments["id"] = "cc.plain"
        let outcome = try await call(AddFindingTool(store: store), arguments)
        #expect(outcome.result["sureness"] == "notVerySure")
        let finding = try #require(store.findings(for: DebugFixtures.AppID.lumen).fromAssistants.first { $0.id == "cc.plain" })
        #expect(finding.sureness == "Not very sure")
        // Without evidence, howSure is still needed.
        var bare = base
        bare["id"] = "cc.bare"
        #expect(try await call(AddFindingTool(store: store), bare).result["status"] == "refused")
    }

    @Test func theAssistantCanOnlyLowerWhatTheCountsEarn() {
        let sure = FindingRecount.make(FindingEvidence(metric: .viewRate, count: 4, total: 200, territory: "BR"), in: brazil)
        #expect(AddFindingTool.sureness(given: .sure, recounts: [sure]) == .notVerySure)
        #expect(AddFindingTool.sureness(given: nil, recounts: []) == .notVerySure)
        #expect(AddFindingTool.sureness(given: .fairlySure, recounts: []) == .fairlySure)
        // A plain count earns nothing either way.
        let count = FindingRecount.make(FindingEvidence(metric: .impressions, count: 200, territory: "BR"), in: brazil)
        #expect(count.bars == nil)
        #expect(AddFindingTool.sureness(given: .sure, recounts: [count]) == .sure)
    }

    // MARK: - The app's own code

    @Test func aFixInTheAppsCodeIsFiledUnderApp() async throws {
        var arguments = base
        arguments["area"] = "app"
        arguments["howSure"] = "Onboarding never shows Premium: 0 of 412 trials started there."
        arguments["id"] = "cc.app"
        #expect(try await call(AddFindingTool(store: store), arguments).result["status"] == "added")
        let finding = try #require(store.findings(for: DebugFixtures.AppID.lumen).fromAssistants.first { $0.id == "cc.app" })
        #expect(finding.action == .appCode)
        #expect(finding.area == .app)
        #expect(finding.area.section == .analytics)
        #expect(FindingAction.appCode.isInsideAnalytics)
        #expect(FindingAction.appCode.section == nil)
        #expect(FindingAction.appCode.title == "Copy for the App’s Project")
        let text = FindingProjectText.text(finding)
        #expect(text.hasPrefix("Germany opens the page less\nFewer views per impression than the rest."))
        #expect(text.contains("How sure: Not very sure"))
    }

    @Test func followingAFixInTheAppsCodeOpensNothing() {
        let navigator = WorkspaceNavigator(section: .analytics)
        navigator.follow(.appCode, origin: AnalyticsOrigin(appID: "app", text: "A finding", tab: .whatToTry))
        #expect(navigator.section == .analytics)
        #expect(navigator.analyticsOrigin == nil)
        #expect(navigator.requestedAnalyticsTab == nil)
    }
}
#endif
