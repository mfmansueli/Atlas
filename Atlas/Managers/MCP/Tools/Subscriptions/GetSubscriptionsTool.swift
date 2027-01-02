//
//  GetSubscriptionsTool.swift
//  Atlas
//

import Foundation

/// `get_subscriptions`: an app's subscription groups with their
/// subscriptions (each with its introductory offer, promotional offers,
/// win-back offers, offer codes and App Review screenshot), its in-app
/// purchases, and the new subscriptions and in-app purchases waiting in
/// Review & Push, so an assistant proposes only what's missing.
struct GetSubscriptionsTool: MCPTool {
    var suggestions: @MainActor () -> WaysToPaySuggestionStore = { .shared }
    var waysReader: @MainActor (any PushTransport) -> any WaysToPayReading = { WaysToPayReader(transport: $0) }

    let definition = MCPToolDefinition(
        name: "get_subscriptions",
        title: "Get subscriptions",
        description: """
        Reads what an app sells in App Store Connect: each subscription group (id, referenceName) with its \
        subscriptions (id, productId, name, duration, state, level in the group (1 offers the most; queuedLevel when \
        another waits), price in the United States, introductoryOffer, \
        promotionalOffers, winBackOffers and offerCodes with every attribute, their territories, US price, \
        territoryPrices priced apart (promotional offers), custom codes and one-time code batches, queuedOffers \
        waiting in Review & Push, reviewScreenshot), its in-app purchases (type, state, offerCodes with every \
        attribute, territories, US price, custom codes and one-time code batches, queuedOffers, reviewScreenshot), \
        and the new subscriptions (queued, each with the queuedOffers that wait for it) and in-app purchases \
        (queuedInAppPurchases) already waiting in Review & Push. reviewScreenshot.state MISSING keeps a product in \
        Missing Metadata. Use it before propose_subscription, propose_subscription_levels, propose_in_app_purchase, \
        propose_introductory_offer, \
        propose_end_introductory_offer, propose_promotional_offer, propose_win_back_offer, propose_offer_code, \
        propose_in_app_purchase_offer_code and \
        propose_purchase_review_screenshot; reviewScreenshotUploadURL is where review screenshots go first, \
        offerDurations lists the durations each offer mode takes and offerRules the offers' limits. waysToPay: true adds \
        how people can pay each subscription (paying a year monthly, lower prices for groups: on, off, scheduled, queued \
        or suggested; unknown when it couldn't be read), before propose_ways_to_pay.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "waysToPay": ["type": "boolean", "description": "true: also how people can pay each subscription. It reads more, so ask only when needed."],
            ],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let catalog = try await MCPPriceCatalog.load(app: arguments.string("appId"), in: context.workspace)
        let app = catalog.app
        let queue = context.workspace.changes
        let setup = PurchaseSetupQueue(app: app, queue: queue)
        let reader = PurchaseExtrasReader(transport: context.workspace.services.push)
        var extras: [String: PurchaseExtras] = [:]
        _ = try? await ConcurrentReads.map(catalog.catalog.groups.flatMap(\.products)) { @MainActor product in
            try? await reader.extras(for: product)
        } arrived: { product, read in
            extras[product.id] = read
        }
        let asksWays = try arguments.optionalBool("waysToPay") == true
        let subscriptions = catalog.catalog.groups.filter { !$0.isInAppPurchases }.flatMap(\.products)
        let ways = asksWays ? await MCPWaysToPayJSON.read(subscriptions, reader: waysReader(context.workspace.services.push)) : [:]
        var groups: [JSONValue] = []
        for group in catalog.catalog.groups where !group.isInAppPurchases {
            let levels = SubscriptionLevels.make(group: group, in: queue, appID: app.id)
            let subscriptions = group.products.map { product -> JSONValue in
                guard case var .object(json) = Self.product(product, extras: extras[product.id], setup: setup) else { return .null }
                json.merge(Self.level(of: product, in: levels)) { $1 }
                guard asksWays else { return .object(json) }
                json["waysToPay"] = MCPWaysToPayJSON.json(ways[product.id], product: product, app: app, queue: queue, suggestions: suggestions())
                return .object(json)
            }
            groups.append(["id": .string(group.id), "referenceName": .string(group.name), "subscriptions": .array(subscriptions)])
        }
        let purchases = catalog.catalog.inAppPurchases.map { Self.product($0, extras: extras[$0.id], setup: setup) }
        let queued: [JSONValue] = NewSubscriptionChangeBuilder.queued(in: queue, appID: app.id).map { change in
            // The offers proposed for it, pushed after it.
            Self.queued(change, offers: SubscriptionOfferChanges.waiting(for: change, in: queue))
        }
        let queuedPurchases: [JSONValue] = NewInAppPurchaseChangeBuilder.queued(in: queue, appID: app.id).map { Self.queued($0) }
        let result: JSONValue = [
            "appId": .string(app.id),
            "app": .string(app.name),
            "bundleId": .string(app.bundleID),
            "primaryLocale": .string(app.primaryLocale ?? StoreLocale.englishUS.code),
            "groups": .array(groups),
            "inAppPurchases": .array(purchases),
            "queued": .array(queued),
            "queuedInAppPurchases": .array(queuedPurchases),
            "durations": .array(SubscriptionPeriod.allCases.map { .string($0.rawValue) }),
            "inAppPurchaseTypes": .array(NewInAppPurchaseKind.allCases.map { .string($0.rawValue) }),
            "offerDurations": Self.offerDurations,
            "offerRules": Self.offerRules,
            "reviewScreenshotUploadURL": .string(MCPEndpoint.reviewScreenshotUploadURL(
                port: context.port, token: PurchaseReviewScreenshotUploads.shared.token, appID: app.id
            )),
        ]
        return .read(result, target: String(localized: "\(app.name) · subscriptions"))
    }

    /// Each offer mode's durations, for a monthly subscription; pay as you
    /// go takes the subscription's own period.
    private static var offerDurations: JSONValue {
        .object(Dictionary(uniqueKeysWithValues: OfferPaymentMode.allCases.map { mode in
            let durations = mode == .payAsYouGo
                ? ["the subscription's own duration"]
                : mode.allowedDurations(for: .oneMonth).map(\.rawValue)
            return (mode.apiValue, JSONValue.array(durations.map { .string($0) }))
        }))
    }

    /// The limits the offer tools check, so a proposal fits the first time.
    private static var offerRules: JSONValue {
        [
            "nameLength": .int(SubscriptionOfferRules.nameLength),
            "identifierCharacters": "letters, digits, _ and ., up to 64",
            "activePromotionalOffersPerSubscription": .int(SubscriptionOfferRules.activePerSubscription),
            "activeOfferCodesPerSubscription": .int(SubscriptionOfferRules.activePerSubscription),
            "activeInAppPurchaseOfferCodesPerApp": .int(SubscriptionOfferRules.activeInAppPurchaseCodesPerApp),
            "inAppPurchaseCustomerEligibilities": .array(InAppPurchaseOfferCodeEligibility.allCases.map { .string($0.rawValue) }),
            "winBackOffer": [
                "paidMonths": .array(SubscriptionOfferRules.paidMonths.map { .int($0) }),
                "sinceLastSubscribedMonths": bounds(SubscriptionOfferRules.sinceMonths),
                "waitMonths": bounds(SubscriptionOfferRules.waitMonths),
                "minimumDays": .int(SubscriptionOfferRules.winBackDays),
                "startDate": "tomorrow or later",
                "subscription": "approved by App Review",
            ],
            "numberOfCodes": bounds(SubscriptionOfferRules.numberOfCodes),
            "codesByAppleHelp": [
                "oneTimeCodesPerBatch": bounds(OfferCodeEnvironment.production.usualBatch),
                "sandboxOneTimeCodesPerBatch": bounds(OfferCodeEnvironment.sandbox.usualBatch),
                "customCodeRedemptionsAtATime": .int(SubscriptionOfferRules.customCodeRedemptions),
                "monthsAtMost": .int(SubscriptionOfferRules.codeMonths),
            ],
            "customCode": "letters and digits, up to 64; one offer of the app has it while it redeems; customers see it",
            "textRules": .string("""
            Reference names, identifiers and offer code names are only seen by the developer. A custom code is typed by \
            customers: no other platforms, betas or placeholders.
            """),
        ]
    }

    private static func bounds(_ range: ClosedRange<Int>) -> JSONValue {
        ["minimum": .int(range.lowerBound), "maximum": .int(range.upperBound)]
    }

    private static func product(_ product: PricingProduct, extras: PurchaseExtras?, setup: PurchaseSetupQueue) -> JSONValue {
        guard case var .object(json) = self.product(product) else { return .null }
        let target = PurchaseSetupTarget.existing(product)
        if !product.isInAppPurchase {
            json["introductoryOffer"] = extras.map { $0.introductorySummary.map(JSONValue.string) ?? .null } ?? "unknown"
            if let offer = setup.queuedIntroductoryOffer(for: target) {
                json["queuedIntroductoryOffer"] = .string("\(offer.summary) · \(offer.territories.title)")
            }
            let queued = SubscriptionOfferChanges.queued(in: setup.queue, appID: setup.app.id, subscriptionID: product.id)
            json.merge(MCPSubscriptionOffersJSON.fields(extras: extras, queued: queued)) { $1 }
        } else {
            let queued = SubscriptionOfferChanges.queued(in: setup.queue, appID: setup.app.id, subscriptionID: product.id)
            json.merge(MCPInAppPurchaseOfferCodesJSON.fields(extras: extras, queued: queued, purchasePrice: product.basePrice)) { $1 }
        }
        var screenshot: [String: JSONValue] = ["state": .string(extras?.reviewScreenshot.code ?? "UNKNOWN")]
        if let name = extras?.reviewScreenshot.fileName { screenshot["fileName"] = .string(name) }
        if let queued = setup.queuedReviewScreenshot(for: target) { screenshot["queued"] = .string(queued.fileName) }
        json["reviewScreenshot"] = .object(screenshot)
        return .object(json)
    }

    private static func product(_ product: PricingProduct) -> JSONValue {
        var json: [String: JSONValue] = [
            "id": .string(product.id),
            "productId": .string(product.productID),
            "name": .string(product.name),
            "state": .string(product.reviewState),
        ]
        if let period = product.period { json["duration"] = .string(period.rawValue) }
        if let type = product.inAppPurchaseType { json["type"] = .string(type) }
        json["priceUSD"] = product.basePrice.map(MCPPriceValue.json) ?? .null
        return .object(json)
    }

    /// `level`, null when App Store Connect gave none, and `queuedLevel`
    /// while another waits in Review & Push.
    private static func level(of product: PricingProduct, in levels: SubscriptionLevels) -> [String: JSONValue] {
        var json: [String: JSONValue] = ["level": product.groupLevel.map { .int($0) } ?? .null]
        if let plan = levels.plan(id: product.id), plan.isMoving, let level = plan.level { json["queuedLevel"] = .int(level) }
        return json
    }

    private static func queued(_ change: PendingChange, offers: [PendingChange]? = nil) -> JSONValue {
        let fields = Dictionary((change.creation?.fields ?? []).map { ($0.id, $0.newValue) }, uniquingKeysWith: { first, _ in first })
        var json: [String: JSONValue] = [
            "changeId": .string(change.id),
            "referenceName": .string(change.title),
            "productId": .string(fields["productId"] ?? ""),
            "group": .string(fields["group"] ?? ""),
            "summary": .string(change.newValue),
            "by": .string(change.source.title),
        ]
        if let offer = IntroductoryOfferChangeBuilder.offer(in: change) {
            json["introductoryOffer"] = .string("\(offer.summary) · \(offer.territories.title)")
        }
        if let level = NewSubscriptionChangeBuilder.placement(of: change)?.level { json["level"] = .int(level) }
        json["reviewScreenshot"] = PurchaseReviewScreenshotChangeBuilder.screenshot(in: change).map { .string($0.fileName) } ?? "MISSING"
        if let offers { json["queuedOffers"] = .array(offers.map(MCPSubscriptionOffersJSON.queued)) }
        if let blocked = change.blockedReason { json["blockedReason"] = .string(blocked) }
        return .object(json)
    }
}
