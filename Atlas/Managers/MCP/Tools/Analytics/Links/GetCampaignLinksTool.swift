//
//  GetCampaignLinksTool.swift
//  Atlas
//

import Foundation

/// `get_campaign_links`: the app's campaign links (Analytics → Links) with
/// what each one brought. Reads what this Mac has; never downloads.
struct GetCampaignLinksTool: MCPTool {
    var store = AnalyticsStore.shared
    var links = CampaignLinkStore.shared

    let definition = MCPToolDefinition(
        name: "get_campaign_links",
        title: "Get campaign links",
        description: """
        The app's campaign links (App Store links with a name, one for each place it's shared) with the page views and \
        first-time downloads each brought over the last 7, 28 (default) or 90 days, most downloads first. madeInAtlas is \
        false for a campaign Apple's reports name that was made elsewhere. status is counted, fewerThan5 or waiting; the \
        last two are never 0. suggested lists the links waiting for the person. Suggest one with propose_campaign_link.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "days": ["type": "integer", "enum": [7, 28, 90], "description": "Days counted back from the newest day; 28 by default."],
            ],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let days = try AnalyticsMCPContext.days(arguments)
        let provider = links.providerNumber(for: context.workspace.linkAccount())
        let own = links.links(for: app.id)
        let dataset = store.setup(for: app.id) == .ready ? store.dataset(for: app, sellsSubscriptions: true) : nil
        let period = dataset.flatMap { FunnelReport.make($0, days: days)?.period }
        let campaigns = dataset.flatMap { dataset in
            period.map { BreakdownTable.make(dataset, dimension: .campaign, period: $0, context: .empty) }
        }
        let report = CampaignLinksReport.make(app: app, links: own, campaigns: campaigns, settled: dataset?.settledThrough, provider: provider)
        var notes = [MCPCampaignLinks.numbersNote, MCPCampaignLinks.nameNote]
        if provider == nil { notes.append(MCPCampaignLinks.providerNote) }
        if dataset == nil {
            notes.append("Analytics has no reports for \(app.name) on this Mac, so no link has a number. The person turns them on in Analytics.")
        }
        if let text = report.insteadText { notes.append(text) }
        let result: JSONValue = [
            "appId": .string(app.id),
            "app": .string(app.name),
            "period": campaigns.map { AnalyticsMCPJSON.period($0.period) } ?? .null,
            "hasProviderNumber": .bool(provider != nil),
            "links": .array(report.rows.map(MCPCampaignLinks.row)),
            "suggested": .array(own.suggestions.map(MCPCampaignLinks.suggestion)),
            "notes": .array(notes.map(JSONValue.string)),
        ]
        return .read(result, target: String(localized: "\(app.name) · Links", comment: "kind:other"))
    }
}
