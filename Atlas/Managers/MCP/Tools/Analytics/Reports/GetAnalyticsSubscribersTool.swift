//
//  GetAnalyticsSubscribersTool.swift
//  Atlas
//

import Foundation

struct GetAnalyticsSubscribersTool: MCPTool {
    var store = AnalyticsStore.shared

    let definition = MCPToolDefinition(
        name: "get_analytics_subscribers",
        title: "Get subscribers by page, campaign and offer",
        description: """
        Reads Apple's App Store Subscription Event and State reports (every subscriber, not a sample) for the last 7, 28 \
        (default) or 90 days: trials, paid subscribers and trial → paid by product page, campaign and source (where each \
        subscriber downloaded the app from); each offer by name with how many paid the regular price afterwards against \
        the average of every offer (`firstRenewal` when too young to tell); subscribers Apple couldn't charge, recovered \
        and lost to billing; Billing Grace Period on or off; plan changes and cancellation reasons; and, from the newest \
        state day, how many are in a grace period or billing retry, and `renewalOff`: how many of the active subscribers \
        turned renewal off (counts, never a rate; they keep access until their period ends). With `by`, `rows` replaces the page, campaign and \
        source lists with one split: by product page, campaign, source, territory, device or offer. Complements \
        get_analytics_subscriptions (Sales and Trends). Read-only: Billing Grace Period is turned on only by the \
        person, in Atlas.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "days": ["type": "integer", "description": "7, 28 or 90. Leave it out for 28."],
                "by": AnalyticsMCPBreakdown.schema(Self.breakdowns, leftOut: "Leave it out for product page, campaign and source."),
            ],
            required: ["appId"]
        )
    )

    /// What `by` splits subscribers by.
    static let breakdowns = ["productPage", "campaign", "source", "territory", "device", "offer"]

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let analytics = try await AnalyticsMCPContext.load(app: arguments.string("appId"), in: context.workspace, store: store)
        let breakdown = try AnalyticsMCPBreakdown.dimension(arguments, allowed: Self.breakdowns)
        let days = try AnalyticsMCPContext.days(arguments)
        guard let period = analytics.reportsPeriod(days: days), let report = LifecycleReport.make(analytics.reports, period: period) else {
            throw MCPToolError.unavailable(analytics.noRows(.subscriptionEvents))
        }
        let reports = analytics.reports
        let all = reports.subscribers(in: period) { _ in true }
        let average = all.trialToPaidFraction
        func split(_ dimension: ReportDimension) -> JSONValue {
            let reports = reports.split(by: dimension)
            let events = reports.records(.subscriptionEvents).within(period)
            return .array(AnalyticsMCPBreakdown.names(events, dimension).map { name in
                let counts = reports.subscribers(in: period) { AnalyticsMCPBreakdown.key($0, dimension) == name }
                return ["name": .string(name), "subscribers": AnalyticsMCPContext.subscribers(counts, average: average)]
            })
        }
        let grace = analytics.dataset.gracePeriod
        var result: [String: JSONValue] = [
            "appId": .string(analytics.app.id),
            "app": .string(analytics.app.name),
            "reports": .array([analytics.reportStatus(.subscriptionEvents), analytics.reportStatus(.subscriptionStates)]),
            "period": AnalyticsMCPJSON.period(period),
            "all": AnalyticsMCPContext.subscribers(all),
            "offers": .array(report.offers.map { offer in
                [
                    "name": .string(offer.name), "type": .string(offer.type), "started": .int(offer.started),
                    "paidAfterwards": .int(offer.paidAfterwards), "rate": AnalyticsMCPJSON.rate(offer.rate),
                    "firstRenewal": offer.firstRenewal.map { .string($0.iso) } ?? .null,
                ]
            }),
            "offerAverage": report.offerAverage.map { .double(($0 * 1000).rounded() / 1000) } ?? .null,
            "billing": [
                "couldNotBeCharged": .int(report.couldNotCharge), "recovered": .int(report.recovered), "lost": .int(report.lost),
                "lostPerMonth": .int(report.lostPerMonth),
                "inGracePeriodNow": AnalyticsMCPJSON.count(report.inGracePeriod), "inBillingRetryNow": AnalyticsMCPJSON.count(report.inBillingRetry),
                "billingGracePeriod": grace.map { ["on": .bool($0.isOn), "days": $0.duration.map { .int($0.days) } ?? .null] } ?? .null,
            ],
            "renewalOff": report.renewalOff.map {
                ["count": .int($0.count), "activeSubscribers": .int($0.active), "on": .string($0.day.iso)]
            } ?? .null,
            "planChanges": .array(report.planChanges.map { ["change": .string($0.name), "count": .int($0.count)] }),
            "cancellationReasons": .array(report.cancelReasons.filter { $0.count > 0 }.map { ["reason": .string($0.name), "count": .int($0.count)] }),
        ]
        result["notes"] = .array([.string(AnalyticsMCPContext.detailedNote)])
        if let breakdown {
            result["by"] = .string(breakdown.name)
            result["rows"] = split(breakdown.dimension)
        } else {
            result["byProductPage"] = split(.page)
            result["byCampaign"] = split(.campaign)
            result["bySource"] = split(.source)
        }
        return .read(.object(result), target: "\(analytics.app.name) · Subscribers")
    }
}
