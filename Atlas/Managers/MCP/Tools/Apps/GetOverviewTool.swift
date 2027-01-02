//
//  GetOverviewTool.swift
//  Atlas
//

import Foundation

/// `get_overview`: one app at a glance, as Atlas's Overview shows it: the
/// store page (version, languages, what's missing, machine-translated or
/// over the limit), pricing (products, countries at Apple's price or set by
/// hand, held back), App Information (age rating, App Privacy, App Review
/// contact), what waits in Review & Push per section, and the suggestions
/// and reviews waiting. Each part that can't be read says so. Read-only.
struct GetOverviewTool: MCPTool {
    var reviews = ReviewsStore.shared
    var analytics = AnalyticsStore.shared
    var now: () -> Date = { .now }

    let definition = MCPToolDefinition(
        name: "get_overview",
        title: "Get an app's overview",
        description: """
        Reads one app at a glance, as Atlas's Overview shows it: storePage (the version being prepared and its state, \
        NOT_IN_APP_STORE_CONNECT while it's only in Atlas, with onTheAppStore the one people have; how many \
        languages, completeness 0–1, fields missing, machine-translated or over the limit), pricing \
        (subscriptions and in-app purchases with their base price, countries at Apple's equalized price or set by \
        hand, countries where the price likely holds people back), appInformation (age rating, ageRatingDue: the \
        questions Apple wants answered by a day from every app, with or without an update; App Privacy, \
        privacy URLs missing, App Review contact complete), waiting (changes in Review & Push per section), \
        suggestionsToReview, reviews needing a reply, and appReview (the App Review checks' last report: risks, the \
        most serious three; get_review_risks has the evidence and fixes), and forAPlan (for a grow plan: the funnel's \
        headline for 28 days, what blocks submitting the version, the changes still being measured, the current plan and \
        the app changes waiting for a build). A part Atlas couldn't read has an error instead. Start here \
        to decide what to work on, then read the section's own get_ tool. Read-only.
        """,
        inputSchema: MCPToolDefinition.schema(
            ["appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps.")],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let services = context.workspace.services
        let today = now()
        async let storePage = Self.part { try await Self.json(services.storePage.summary(for: app)) }
        async let pricing = Self.part { try await Self.json(services.pricing.summary(for: app)) }
        async let information = Self.part { try await Self.json(services.appInformation.summary(for: app), now: today) }
        async let release = Self.releaseStatus(app, in: context)
        let queue = context.workspace.changes
        var waiting: [String: JSONValue] = [:]
        for section in AppWorkspaceSection.allCases {
            let count = queue.count(for: app.id, section: section)
            if count > 0 { waiting[section.rawValue] = .int(count) }
        }
        let archive = reviews.archive(for: app.id)
        var result: [String: JSONValue] = await [
            "appId": .string(app.id),
            "app": .string(app.name),
            "storePage": storePage,
            "pricing": pricing,
            "appInformation": information,
            "pricingMode": .string(context.workspace.pricingModes.mode(for: app.id).rawValue),
            "waiting": .object(waiting),
            "waitingTotal": .int(queue.count(for: app.id)),
            "suggestionsToReview": .int(context.workspace.suggestions?.toReview(for: app.id).count ?? 0),
        ]
        let read = await release
        if let status = try? read.get(), let draft = Self.writtenDraft(after: status, app: app, in: queue), let storePage = result["storePage"] {
            result["storePage"] = Self.adding(draft, live: status.version.versionString, to: storePage)
        }
        let risks = ReviewRiskCenter.shared
        result["appReview"] = Self.appReview(
            risks.lastReport(for: app.id),
            isOutOfDate: risks.isBehind(
                app.id, stamp: ReviewRiskQueueStamp.make(for: app.id, changes: queue, notes: services.appInformation.notes)
            )
        )
        result["forAPlan"] = await Self.forAPlan(app: app, release: read, in: context, analytics: analytics, now: today)
        if archive.fetchedAt != nil {
            result["reviews"] = ["needReply": .int(archive.needsReplyCount), "repliesSuggested": .int(archive.openSuggestionCount)]
        }
        return .read(.object(result), target: String(localized: "\(app.name) · Overview", comment: "kind:other"))
    }

    /// The App Review checks' last report, short: how many risks, the most
    /// serious three, and when it ran. get_review_risks has the rest.
    /// Out of date, it says so: a change waiting in Review & Push may have
    /// fixed one.
    static func appReview(_ report: ReviewRiskReport?, isOutOfDate: Bool = false) -> JSONValue {
        guard let report else {
            return ["checked": false, "next": "Call get_review_risks to check what App Review may reject."]
        }
        return [
            "checked": true,
            "checkedAt": .string(report.checkedAt.ISO8601Format()),
            "summary": .string(report.summary),
            "risks": .int(report.risks.count),
            "blocksReview": .int(report.blockingCount),
            "notChecked": .int(report.notChecked.count),
            "top": .array(report.risks.prefix(3).map { risk in
                ["title": .string(risk.title), "guideline": .string(risk.guideline), "level": .string(risk.level.rawValue)]
            }),
            "upToDate": .bool(!isOutOfDate),
            "next": isOutOfDate
                ? "What waits in Review & Push changed since: call get_review_risks for the risks as they are now."
                : "Call get_review_risks for the evidence and the fix of each.",
        ]
    }

    /// A part of the overview, or why it couldn't be read.
    private static func part(_ read: @MainActor () async throws -> JSONValue) async -> JSONValue {
        do {
            return try await read()
        } catch {
            return ["error": .string(error.localizedDescription)]
        }
    }

    static func json(_ summary: StorePageSummary) -> JSONValue {
        [
            "version": summary.versionString.map(JSONValue.string) ?? .null,
            "state": summary.versionState.map(JSONValue.string) ?? .null,
            "editable": .bool(summary.hasEditableVersion),
            "languages": .int(summary.localeCount),
            "locales": .array(summary.localeCodes.map(JSONValue.string)),
            "completeness": .double((summary.completeness * 100).rounded() / 100),
            "missingFields": .int(summary.missingCount),
            "machineTranslated": .int(summary.machineTranslatedCount),
            "overLimit": .int(summary.overLimitCount),
        ]
    }

    static func json(_ summary: PricingSummary) -> JSONValue {
        [
            "subscriptionGroups": .int(summary.groupCount),
            "subscriptions": .int(summary.subscriptionCount),
            "inAppPurchases": .int(summary.inAppPurchaseCount),
            "products": .array(summary.products.map { product in
                [
                    "productId": .string(product.id),
                    "name": .string(product.name),
                    "duration": .string(product.duration),
                    "basePrice": product.basePrice.map(JSONValue.string) ?? .null,
                    "inAppPurchase": .bool(product.isInAppPurchase),
                ]
            }),
            "countriesFor": summary.reportedProductName.map(JSONValue.string) ?? .null,
            "equalizedCountries": .int(summary.equalizedTerritoryCount),
            "customCountries": .int(summary.customTerritoryCount),
            "heldBackCountries": summary.heldBackTerritoryCount.map(JSONValue.int) ?? .null,
            "baseCountry": .string(summary.baseTerritoryName),
        ]
    }

    static func json(_ summary: AppInformationSummary, now: Date = .now) -> JSONValue {
        var object: [String: JSONValue] = [
            "ageRating": summary.ageRating.map(JSONValue.string) ?? .null,
            "category": summary.category.map(JSONValue.string) ?? .null,
            "appPrivacy": [
                "worksheet": .string(summary.privacy.worksheetTitle),
                "openQuestions": .int(summary.privacy.openQuestionCount),
            ],
            "appReviewComplete": .bool(summary.isAppReviewComplete),
        ]
        if let urls = summary.privacyURLs {
            object["privacyPolicyMissing"] = .int(urls.missingPolicyCount)
            // Only a tvOS app can miss them.
            if urls.missingTVPolicyCount > 0 { object["appleTVPrivacyPolicyMissing"] = .int(urls.missingTVPolicyCount) }
        }
        if let deadline = AgeRatingDeadline(unanswered: summary.unansweredAgeRating, now: now) { object["ageRatingDue"] = deadline.mcpJSON }
        return .object(object)
    }
}
