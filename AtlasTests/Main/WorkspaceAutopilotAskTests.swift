//
//  WorkspaceAutopilotAskTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// What the Autopilot bar's actions ask Claude Code: proposals only,
/// with the run's purpose the section's asking buttons look for.
@Suite("WorkspaceAutopilotAsk")
struct WorkspaceAutopilotAskTests {
    @Test func whatsNewNamesTheVersionAndProposes() throws {
        let ask = try #require(WorkspaceAutopilotAsk.make(.writeWhatsNew, app: "Lumen", version: "1.4"))
        #expect(ask.prompt.contains("version 1.4"))
        #expect(ask.prompt.contains("suggest_fields"))
        #expect(ask.subject == "Store Page · What’s New")
    }

    @Test func sectionAsksShareTheSectionsPurpose() throws {
        #expect(try #require(WorkspaceAutopilotAsk.make(.draftReplies, app: "Lumen")).purpose == ReviewsAskPrompt.purpose)
        #expect(try #require(WorkspaceAutopilotAsk.make(.writeEventTexts, app: "Lumen")).purpose == InAppEventsAskPrompt.purpose)
        #expect(try #require(WorkspaceAutopilotAsk.make(.writeRetentionOffer, app: "Lumen")).purpose == RetentionAskPrompts.purpose)
        #expect(try #require(WorkspaceAutopilotAsk.make(.recaptureSome, app: "Lumen")).purpose == .autopilot)
    }

    @Test func recaptureAsksOnlyForWhatChanged() throws {
        let ask = try #require(WorkspaceAutopilotAsk.make(.recaptureSome, app: "Lumen"))
        #expect(ask.prompt.contains("request_recapture"))
        #expect(ask.prompt.contains("mark_captures_stale"))
        #expect(ask.prompt.contains("Don't start a new run"))
    }

    @Test func analyticsNeverQuotesWhatsTooFewToTell() throws {
        for action in [WorkspaceAutopilotAction.findWhatToTry, .explainChange, .suggestPrices] {
            let ask = try #require(WorkspaceAutopilotAsk.make(action, app: "Lumen"))
            #expect(ask.prompt.contains("tooFewToTell"), "\(action)")
        }
    }

    /// The three Analytics asks read what happened before proposing, and
    /// carry the same rules (audit 29 Nov).
    @Test(arguments: [WorkspaceAutopilotAction.findWhatToTry, .explainChange, .suggestPrices])
    func analyticsAsksReadOutcomesFirst(_ action: WorkspaceAutopilotAction) throws {
        let prompt = try #require(WorkspaceAutopilotAsk.make(action, app: "Lumen")).prompt
        for tool in ["get_overview", "get_push_history", "get_analytics_changes", "get_price_history"] {
            #expect(prompt.contains(tool), "\(action) reads \(tool)")
        }
        #expect(prompt.contains("measuring"), "skips what's still measured")
        #expect(prompt.contains("what blocks App Review, then revenue, then reach, then polish"))
        #expect(prompt.contains("fewer than 1 in 10"), "a bound for a 0 count")
        #expect(prompt.contains("newest 3 days"), "late days")
        #expect(prompt.contains("skip the page"), "downloads straight from search")
        #expect(prompt.contains("own traffic"))
        #expect(prompt.contains("Search row of get_analytics_breakdown"), "a search rate comes from search")
    }

    @Test func pricesCountStartsPerDownload() throws {
        let prompt = try #require(WorkspaceAutopilotAsk.make(.suggestPrices, app: "Lumen")).prompt
        #expect(prompt.contains("starts per download"))
    }

    @Test func aChangeIsntCreditedWhenOthersWentOutToo() throws {
        let prompt = try #require(WorkspaceAutopilotAsk.make(.explainChange, app: "Lumen")).prompt
        #expect(prompt.contains("don't credit one of them"))
    }

    @Test func theChatAndTheServerOrderByImpact() {
        #expect(ClaudeCodePermissions.chatPrompt.contains("what blocks App Review, then revenue, then reach, then polish"))
        #expect(MCPEndpoint.instructions.contains("order fixes by impact (blocks App Review, then revenue, reach, polish)"))
        #expect(MCPEndpoint.instructions.contains("give a bound when a count is 0"))
    }
}
