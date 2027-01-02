//
//  GetAnalyticsFunnelTool.swift
//  Atlas
//

import Foundation

struct GetAnalyticsFunnelTool: MCPTool {
    var store = AnalyticsStore.shared

    let definition = MCPToolDefinition(
        name: "get_analytics_funnel",
        title: "Get the App Store funnel",
        description: """
        Reads an app's funnel from the reports Atlas downloaded from Apple: impressions → product page views → \
        first-time downloads → trial starts → paid starts, for the last 7, 28 (default) or 90 days and the same number of days \
        before. Each step has its count and its rate from the step before with a 90% range. The page view rate leaves out page \
        views from links, and the download rate counts only downloads that opened the page first, so quote a rate's own \
        `count` and `of`, never the steps' counts divided; `status: tooFewToTell` means the \
        numbers are too small for a rate, so don't quote one (`below90`, when given, is its 90% upper bound). \
        `againstPrevious` says whether the rate moved for sure (higherSure, lowerFairlySure, aboutTheSame…) and \
        `countAgainstPrevious` whether the count did: quote a count's change only when it has `change`. `sureness` is how sure \
        the claim is (sure, fairlySure, notVerySure). Paid per trial counts trials that ended, as Subscriptions does. \
        `downloadsPerImpression` is the headline conversion, search and browse only: many downloads skip the page, \
        and `links` (downloads and page views from other apps and websites) have no impressions. App Store Connect's own \
        Conversion Rate is another number: total downloads by unique devices, with every page view counted as an impression. \
        Never compare the two. `stillArriving` names the newest \
        three days: Apple completes a day within three days, so their counts can still rise and a fall that rests on them \
        isn't real yet. `twoPaths` splits downloads into straightFromResults (Get in search results, the page never \
        opened) and fromThePage, with each source's downloads per impression (App Referrer and Web Referrer have no \
        impressions). `leftOutTerritories` lists territories the person left out of Atlas's totals as their own or test \
        traffic: every number excludes them; respect that in plans. `inputs` splits Get taps into straightFromResults \
        (without opening the page) and fromThePage, with \
        downloadsWithoutPage (what the download rate leaves out), mediaViews and Apple's unique counts. `channelMix`, when \
        given, says a rate fell because people came from other sources while no source got worse: don't blame the page for it, \
        and say which `source` has more or less of the traffic. Also returns the open findings, what stops or breaks the app \
        first and then the largest, and `notes` on what's missing: tell the person those. A finding's `aboutAMonth` is about how \
        much it concerns in a month (downloads, trials, paidPlans, subscribers, or dollars of proceeds), from the app's own \
        earlier or usual rates: say "about", never that a fix brings it back; without one, it can't be worked out. Read-only; it answers from this \
        Mac and never asks Apple. Follow with get_analytics_breakdown to find where a step is weak, then propose the fix with \
        the propose_ and suggest_ tools, and add_finding to say why.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "days": ["type": "integer", "description": "7, 28 or 90. Leave it out for 28."],
            ],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let analytics = try await AnalyticsMCPContext.load(app: arguments.string("appId"), in: context.workspace, store: store)
        let report = try analytics.funnel(days: AnalyticsMCPContext.days(arguments))
        let findings = store.findings(for: analytics.app.id)
        let steps: [JSONValue] = report.steps.map { step in
            var object: [String: JSONValue] = [
                "step": .string(step.stage.rawValue),
                "count": AnalyticsMCPJSON.count(step.count),
                "previousCount": AnalyticsMCPJSON.count(report.previousTotals?.count(step.stage)),
            ]
            if let gap = step.gap { object["missing"] = .string(gap.text) }
            if step.countComparison != nil { object["countAgainstPrevious"] = AnalyticsMCPJSON.countComparison(step.countComparison) }
            if step.stage.previous != nil {
                object["rateFromPreviousStep"] = AnalyticsMCPJSON.rate(step.rate)
                object["againstPrevious"] = AnalyticsMCPJSON.comparison(step.comparison)
            }
            return .object(object)
        }
        let result: JSONValue = [
            "appId": .string(analytics.app.id),
            "app": .string(analytics.app.name),
            "period": AnalyticsMCPJSON.period(report.period),
            "previousPeriod": report.previous.map(AnalyticsMCPJSON.period) ?? .null,
            "stillArriving": AnalyticsMCPJSON.arriving(analytics.dataset),
            "steps": .array(steps),
            "inputs": report.totals.inputs.map(AnalyticsMCPJSON.inputs) ?? .null,
            "proceedsUSD": AnalyticsMCPJSON.dollars(report.totals.proceeds),
            // The headline conversion: many downloads skip the page.
            "downloadsPerImpression": AnalyticsMCPJSON.rate(report.impressionRate),
            "links": ["downloads": .int(report.totals.linkDownloads), "pageViews": .int(report.totals.linkPageViews)],
            "downloadsPerImpressionAgainstPrevious": AnalyticsMCPJSON.comparison(report.impressionComparison),
            "channelMix": AnalyticsMCPJSON.channelMix(report.channelMix),
            "twoPaths": AnalyticsMCPJSON.twoPaths(TwoPathReport.make(analytics.dataset, period: report.period)),
            "leftOutTerritories": AnalyticsMCPJSON.leftOut(analytics.dataset),
            "summary": .string("\(report.callout.title). \(report.callout.text)"),
            "findings": .array(findings.open.map { AnalyticsMCPJSON.finding($0, state: findings) }),
            "notes": .array(analytics.notes + AnalyticsMCPJSON.unknownNotes(report.totals, report.previousTotals)),
        ]
        return .read(result, target: "\(analytics.app.name) · Funnel")
    }
}
