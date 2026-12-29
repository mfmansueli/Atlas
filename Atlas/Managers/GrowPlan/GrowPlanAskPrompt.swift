//
//  GrowPlanAskPrompt.swift
//  Atlas
//

import Foundation

/// What Make a Grow Plan asks Claude Code (board 99): read the outcomes
/// first (the overview, Analytics, prices, App Review risks and what's
/// still being measured), then send up to five steps by impact with
/// `propose_plan`. Nothing is pushed; the plan waits on Overview.
enum GrowPlanAskPrompt {
    static let purpose = ClaudeCodeRunPurpose.growPlan

    /// What the request is about, on the bar's strip and in the menu bar.
    static var subject: String {
        String(localized: "Overview · grow plan", comment: "kind:status · what the Autopilot bar's strip says the assistant works on")
    }

    static func ask(app: String) -> WorkspaceAutopilotAsk {
        WorkspaceAutopilotAsk(
            purpose: purpose,
            prompt: text(app: app),
            subject: subject,
            done: String(localized: "Done. The grow plan is on Overview.", comment: "kind:done-state · the Autopilot bar's strip")
        )
    }

    static func text(app: String) -> String {
        String(localized: """
        Make a grow plan for \(app) in Atlas: up to \(GrowPlan.stepLimit) steps that would bring the most downloads, trials \
        and paid subscribers, ordered by impact. Read first, in this order: get_overview (its forAPlan part has the funnel's \
        headline, what blocks submitting the version, the changes still being measured and the plan the person has now), \
        get_analytics_funnel and get_analytics_breakdown for the last 28 days (their notes say which territories are left \
        out; leave them out too), get_analytics_changes, get_prices and get_review_risks. Then send the plan with one \
        propose_plan call. Order: what blocks App Review first, then revenue, reach and polish. Skip what \
        get_analytics_changes still measures and what the current plan already has accepted. Each step: a title (what to \
        do, at most 8 words), why (one number, at most 110 characters), expected (what to see by the check-on day, e.g. \
        "about 1 in 10 start a trial"), impact, area (where it's done; app for a change in the app's own code, with change \
        saying what changes) and confidence. One checkOn date for the whole plan, about 3 weeks out. Never quote a rate \
        marked tooFewToTell. Don't propose the fixes themselves in this run: the person accepts each step first. \
        \(AnalyticsAskRules.text)
        """, comment: "kind:other · the grow plan's prompt for Claude Code")
    }
}
