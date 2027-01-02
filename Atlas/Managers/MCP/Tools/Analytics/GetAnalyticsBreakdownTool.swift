//
//  GetAnalyticsBreakdownTool.swift
//  Atlas
//

import Foundation

struct GetAnalyticsBreakdownTool: MCPTool {
    var store = AnalyticsStore.shared

    let definition = MCPToolDefinition(
        name: "get_analytics_breakdown",
        title: "Break the funnel down",
        description: """
        Splits an app's funnel by `by`: territory (default), language (the territories whose App Store shows that page), \
        source (App Store Search, Browse, App Referrer, Web Referrer…), device or productPage, for the last 7, 28 (default) or \
        90 days. Each row has its counts and three rates (viewRate = page views per impression, downloadRate = downloads per \
        page view, startRate = subscription starts per download) with `againstAverage` better/worse/same, said only when the \
        rate's whole 90% range is above or below the app's average. viewRate leaves out page views from links (App Referrer, \
        Web Referrer: no impression before them), and downloadRate counts only the downloads that opened the page first, so \
        neither is the row's counts divided: quote each rate's own `count` and `of`. viewRate is missing on a row with only \
        links, downloadRate while some days were read before Atlas counted downloads without a page (`notes` say so). \
        Downloads can pass page views: `inputs` splits Get taps into straightFromResults (from search or browse results, \
        without opening the page) and fromThePage, and gives downloadsWithoutPage (what downloadRate leaves out), mediaViews \
        and Apple's unique counts (people, not times). Territory rows also say which language's page they see, \
        whether that page is machine-translated or missing, and the price against purchasing power when known. Apple doesn't \
        link Sales and Trends' starts to a source or a product page: those are null there (get_analytics_subscribers splits \
        trials and paid by page, campaign and source). For productPage, referrer and campaign, when too few people came a day \
        for Apple's daily files, the rows are one calendar month's (or week's) from Apple's own file: `periodFile` names it and `period` is \
        its days, whatever `days` was; each number there is within about 4 of the real one. Rows are sorted by impressions; `limit` \
        (default 40) keeps the largest. Read-only.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "by": MCPToolDefinition.string(
                    "territory, language, source, device, productPage, referrer (the app or website people came from) "
                        + "or campaign (a campaign link's ct token). Leave it out for territory."
                ),
                "days": ["type": "integer", "description": "7, 28 or 90. Leave it out for 28."],
                "limit": ["type": "integer", "description": "The most rows to return. Leave it out for 40."],
            ],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let analytics = try await AnalyticsMCPContext.load(app: arguments.string("appId"), in: context.workspace, store: store)
        let report = try analytics.funnel(days: AnalyticsMCPContext.days(arguments))
        let name = try arguments.optionalString("by") ?? BreakdownDimension.territory.rawValue
        guard let dimension = BreakdownDimension(rawValue: name) else {
            throw MCPToolError.invalidArgument(name: "by", expected: "territory, language, source, device, productPage, referrer or campaign")
        }
        let limit = try max(1, arguments.optionalInt("limit") ?? 40)
        let table = BreakdownTable.make(analytics.dataset, dimension: dimension, period: report.period, context: analytics.context)
        let rows: [JSONValue] = table.rows.prefix(limit).map { row in
            var object = AnalyticsMCPJSON.totals(row.totals)
            object["id"] = .string(row.id)
            object["name"] = .string(row.name)
            object["viewRate"] = AnalyticsMCPJSON.rate(row.viewRate)
            object["downloadRate"] = AnalyticsMCPJSON.rate(row.downloadRate)
            object["startRate"] = AnalyticsMCPJSON.rate(row.startRate)
            if dimension == .territory {
                if let locale = analytics.context.locale(for: row.id) { object["pageLocale"] = .string(locale.code) }
                if let state = analytics.context.textState(for: row.id) { object["pageText"] = .string(state.rawValue) }
                if let price = analytics.context.prices[row.id] {
                    object["price"] = ["now": .string(price.priceText), "purchasingPower": .string(price.suggestedText), "ratio": .double(price.ratio)]
                }
            }
            return .object(object)
        }
        let result: JSONValue = [
            "appId": .string(analytics.app.id),
            "app": .string(analytics.app.name),
            "by": .string(dimension.rawValue),
            "period": AnalyticsMCPJSON.period(table.period),
            "periodFile": table.instead.map { .string($0.name) } ?? .null,
            "stillArriving": AnalyticsMCPJSON.arriving(analytics.dataset),
            "all": .object(AnalyticsMCPJSON.totals(table.totals)),
            "rows": .array(rows),
            "rowsLeftOut": .int(max(0, table.rows.count - limit)),
            "leftOutTerritories": AnalyticsMCPJSON.leftOut(analytics.dataset),
            "notes": .array(analytics.notes + AnalyticsMCPJSON.unknownNotes(table.totals) + [.string(table.footer)]),
        ]
        return .read(result, target: "\(analytics.app.name) · Breakdown by \(dimension.title)")
    }
}
