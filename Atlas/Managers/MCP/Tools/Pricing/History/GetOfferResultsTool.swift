//
//  GetOfferResultsTool.swift
//  Atlas
//

import Foundation

/// `get_offer_results` (board 101): Pricing → Results' trials and offers,
/// the same numbers the page shows. The trials card (trial starts per
/// download, trial → paid, paid without a trial, with how long until
/// Fairly sure at today's traffic), then each introductory offer, other
/// offer and price change pushed (or waiting in Review & Push) read before
/// and after it went live. Read-only.
struct GetOfferResultsTool: MCPTool {
    var now: () -> Date = { .now }

    static let hint = """
    Counts are what Apple's reports have, the newest three days left out (still arriving). trials: since the current \
    introductory offer went live, at most 28 days; tiles are trialStartsPerDownload (the offer's subscription's trials \
    of the app's first downloads), trialToPaid (trials that became paid of the trials that ended) and paidWithoutTrial. \
    Each reading has count and total; under 10 events it's tooFew with `under` (the 90% upper bound as a share): say \
    "fewer than 1 in N", never 0%. howSure is notVerySure, fairlySure or sure. timeToAnswer is the weeks until it's \
    Fairly sure at today's traffic (null: more than a year). changes: each change's rows (metric, before, after, \
    verdict: better, worse, same, tooFew, tooEarly with day of 28, waitingToGoLive, waiting while still in Review & \
    Push); paidPerDownload is what matters. before is the 28 days before it went live, after the days since, up to 28.
    """

    let definition = MCPToolDefinition(
        name: "get_offer_results",
        title: "Get the trial and offer results",
        description: """
        Reads what an app's offers did, as Pricing → Results shows it: trial starts per download, trial → paid and paid \
        without a trial since the current introductory offer went live, how long until that's Fairly sure at today's \
        traffic, and each introductory offer (created, replaced, ended, deleted), promotional or win-back offer, offer \
        code and subscription price change Atlas pushed or has waiting in Review & Push, 28 days before against the days \
        after it went live, with a verdict and how sure. Small counts come as a bound with tooFew: never quote them as \
        0%. Use it before proposing an introductory offer or saying whether one worked; get_price_history has each \
        country's price changes. `hint` explains the fields. Read-only.
        """,
        inputSchema: MCPToolDefinition.schema(
            ["appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps.")],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let catalog = try await MCPPriceCatalog.load(app: arguments.string("appId"), in: context.workspace)
        let app = catalog.app
        let today = now()
        let changes = OfferResultChanges.make(
            appID: app.id, catalog: catalog.catalog, records: context.workspace.pushHistory(),
            queued: context.workspace.changes.changes(for: app.id, section: .subscriptionPricing), today: today
        )
        let input = try await context.workspace.services.pricing.salesInput(for: app)
        let outcome = OfferResultsOutcome.make(changes: changes, input: input, today: today)
        var result = MCPOfferResultsJSON.json(outcome)
        result["appId"] = .string(app.id)
        result["app"] = .string(app.name)
        result["hint"] = .string(Self.hint)
        return .read(.object(result), target: String(localized: "\(app.name) · Trial and offer results", comment: "kind:other"))
    }
}
