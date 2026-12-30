//
//  GetAnalyticsPurchasesTool.swift
//  Atlas
//

import Foundation

struct GetAnalyticsPurchasesTool: MCPTool {
    var store = AnalyticsStore.shared

    let definition = MCPToolDefinition(
        name: "get_analytics_purchases",
        title: "Get one-time purchases",
        description: """
        Reads Apple's App Store Purchases report (every buyer, not a sample) for the last 7, 28 (default) or 90 days: \
        what the app's own price and one-time in-app purchases earned, by product and by where the buyer found the app. \
        `purchases` and `proceedsUSD` are after refunds; proceeds are Apple's estimate in US dollars after its commission \
        and taxes. Subscriptions aren't in it: get_analytics_subscriptions has them. `unknownPurchases` are in-app \
        purchases of products App Store Connect no longer lists, left out because they may be a deleted subscription. \
        A few purchases say little about a source: give the counts, not shares. Read-only.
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
        let days = try AnalyticsMCPContext.days(arguments)
        guard let period = analytics.reportsPeriod(days: days), analytics.reports.hasRows(.purchases) else {
            throw MCPToolError.unavailable(analytics.noRows(.purchases))
        }
        guard let report = PurchasesReport.make(analytics.reports, period: period, products: analytics.context.products) else {
            throw MCPToolError.unavailable(
                analytics.context.products == nil
                    ? "Atlas couldn't read what \(analytics.app.name) sells, so it can't tell one-time purchases from subscriptions. Try again later."
                    : "\(analytics.app.name) sold nothing for a one-time price: every purchase in Apple's report is a subscription."
            )
        }
        func rows(_ rows: [PurchasesReport.Row]) -> JSONValue {
            .array(rows.map { ["name": .string($0.name), "purchases": .int($0.purchases), "proceedsUSD": Self.dollars($0.proceeds)] })
        }
        let result: JSONValue = [
            "appId": .string(analytics.app.id),
            "app": .string(analytics.app.name),
            "report": analytics.reportStatus(.purchases),
            "period": AnalyticsMCPJSON.period(period),
            "purchases": .int(report.purchases),
            "proceedsUSD": Self.dollars(report.proceeds),
            "byProduct": rows(report.products),
            "bySource": rows(report.sources),
            "unknownPurchases": .int(report.unknown),
        ]
        return .read(result, target: "\(analytics.app.name) · One-time purchases")
    }

    private static func dollars(_ amount: Decimal) -> JSONValue {
        .double(NSDecimalNumber(decimal: amount).doubleValue)
    }
}
