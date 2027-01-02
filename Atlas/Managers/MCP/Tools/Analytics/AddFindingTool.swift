//
//  AddFindingTool.swift
//  Atlas
//

import Foundation

struct AddFindingTool: MCPTool {
    var store = AnalyticsStore.shared

    static let areas = "storePage, screenshots, pricing, retention, inAppTexts, productPages, stability, billing or app"

    let definition = MCPToolDefinition(
        name: "add_finding",
        title: "Add an Analytics finding",
        description: """
        Adds a finding to an app's Analytics → What to Try, marked as yours: one thing the numbers say is worth changing. \
        Give `title` (what changes or what you saw, result first, at most \(AssistantTextLimits.titleWords) words and \
        \(AssistantTextLimits.titleCharacters) characters, e.g. “Trial → paid fell to 21% in Germany”), `why` (the strongest \
        evidence, one sentence, one number, at most \(AssistantTextLimits.why) characters), optional `details` (the cause \
        and the rest of the numbers, shown on demand, at most \(AssistantTextLimits.details)), \
        `area` (\(AddFindingTool.areas): the section where the fix is made; app is a change in the app's own code, made in its \
        project, e.g. onboarding that never shows Premium, never inAppTexts for that), `evidence` (up to \
        \(FindingEvidence.limit) {metric, count, total, territory, source, device, page, days, through}: the counts it rests \
        on, as get_analytics_funnel and get_analytics_breakdown gave them), `howSure` (the counts and range behind it; say \
        when a number is small), `read` (what you read for it: the tools, reports or files, shown under the finding) and up \
        to three `numbers` ({label, value, note}). Atlas counts each evidence slice again from what it has: a count off by \
        more than 5% (or 2) is refused with the reason, and how sure is set from the stored counts. Without evidence, \
        sureness is notVerySure unless you say otherwise. Optional `locale` or `territory` (alpha-2) opens that section on \
        the right language or country, and `page` a custom product page by name. Only say what the numbers support, and \
        don't repeat a finding get_analytics_funnel already lists. `id` replaces a finding you added before. A finding \
        changes nothing on the App Store: send the fix itself with the propose_ and suggest_ tools.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "title": MCPToolDefinition.string(
                    "What changes or what you saw, result first: at most \(AssistantTextLimits.titleWords) words and \(AssistantTextLimits.titleCharacters) characters."
                ),
                "why": MCPToolDefinition.why("The strongest evidence, with one number."),
                "details": MCPToolDefinition.detailsProperty,
                "area": MCPToolDefinition.string("\(AddFindingTool.areas). app: a change in the app's own code."),
                "evidence": [
                    "type": "array",
                    "description": .string("""
                    Up to \(FindingEvidence.limit) counts the finding rests on. metric: \(FindingEvidenceMetric.names). count, and \
                    total for a rate (count of total): the `count` and `of` the tool gave with that rate, not the row's page \
                    views or downloads. Optional territory (alpha-2), source (App Store Search, App Store Browse, \
                    App Referrer, Web Referrer), device, page (a product page by Apple's name), days (7, 28 or 90; 28 when left \
                    out) and through (the last day, YYYY-MM-DD; Atlas's newest when left out). Atlas refuses counts that don't \
                    match its own.
                    """),
                    "items": ["type": "object"],
                ],
                "read": [
                    "type": "array", "description": "What you read for it, e.g. get_analytics_retention, Retention Messaging, PaywallView.swift.",
                    "items": ["type": "string"],
                ],
                "page": MCPToolDefinition.string("A custom product page's name, for productPages."),
                "howSure": MCPToolDefinition.string("The counts and the range behind it. Optional with evidence."),
                "sureness": MCPToolDefinition.string("sure, fairlySure or notVerySure. Leave it out for notVerySure, or for what the evidence earns."),
                "numbers": ["type": "array", "description": "Up to three {label, value, note} objects.", "items": ["type": "object"]],
                "locale": MCPToolDefinition.string("A store page locale code such as de-DE, for storePage and screenshots."),
                "territory": MCPToolDefinition.string("A territory's alpha-2 code such as BR, for pricing."),
                "id": MCPToolDefinition.string("The id of a finding you added before, to replace it."),
                "change": MCPToolDefinition.string(
                    "With area app: the change to make in the app's code, at most \(AssistantTextLimits.titleWords) words, e.g. “Show the free week in onboarding”. Change the App… starts from it."
                ),
            ],
            required: ["appId", "title", "why", "area"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let target = "\(app.name) · Finding"
        let title = try arguments.string("title").trimmingCharacters(in: .whitespacesAndNewlines)
        let why = try arguments.string("why").trimmingCharacters(in: .whitespacesAndNewlines)
        let howSure = try arguments.optionalString("howSure") ?? ""
        let details = try arguments.optionalString("details")
        let locale = try arguments.optionalString("locale")
        let territory = try arguments.optionalString("territory").map { $0.uppercased() }
        let evidence = try FindingEvidence.parse(arguments)
        let change = try arguments.optionalString("change")?.trimmingCharacters(in: .whitespacesAndNewlines)
        let refused = Self.textRefusal(title: title, why: why, details: details)
            ?? change.flatMap { AssistantTextLimits.titleRefusal($0, field: "change") }
            ?? refusal(howSure: howSure, hasEvidence: !evidence.isEmpty, locale: locale, territory: territory, app: app)
        if let refused { return .refused(refused, target: target) }
        let recounts = evidence.map { FindingRecount.make($0, in: store.dataset(for: app, sellsSubscriptions: true)) }
        let problems = recounts.flatMap(\.problems)
        if !problems.isEmpty { return Self.refused(problems, recounts: recounts, target: target) }
        let id = try arguments.optionalString("id") ?? "assistant.\(UUID().uuidString.prefix(8).lowercased())"
        var action = try Self.action(area: arguments.string("area"), locale: locale, territory: territory)
        if case .productPage = action, let page = try arguments.optionalString("page") { action = .productPage(name: page) }
        let read = try arguments.optionalStrings("read")
        let sureness = try Self.sureness(given: Self.givenSureness(arguments), recounts: recounts)
        try store.add(
            AnalyticsFinding(
                id: id, source: .assistant(context.clientName), title: title, why: why, numbers: Self.numbers(arguments),
                sureness: sureness, surenessDetail: Self.surenessDetail(howSure, recounts: recounts),
                action: action, date: store.now(), read: read.map { Array($0.prefix(8)) }, details: details,
                codeChange: action == .appCode ? change : nil
            ),
            for: app.id
        )
        var result: [String: JSONValue] = [
            "status": "added", "id": .string(id), "showsIn": "Analytics → What to Try", "sureness": .string(Self.surenessName(sureness)),
        ]
        if !recounts.isEmpty { result["checked"] = .array(recounts.map(Self.json)) }
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [MCPToolOutcome.LogLine(target: target, outcome: .proposed)])
    }

    /// Why the finding can't be kept, in words the assistant can act on.
    /// A title, why or details over the house limits (README-DS §9).
    static func textRefusal(title: String, why: String, details: String?) -> String? {
        if let refusal = AssistantTextLimits.titleRefusal(title, field: "title") { return refusal }
        if why.isEmpty { return "why is empty: give the strongest evidence, with one number." }
        if let refusal = AssistantTextLimits.whyRefusal(why, field: "why") { return refusal }
        if let details { return AssistantTextLimits.detailsRefusal(details, field: "details") }
        return nil
    }

    private func refusal(howSure: String, hasEvidence: Bool, locale: String?, territory: String?, app: StoreApp) -> String? {
        if howSure.isEmpty, !hasEvidence { return "howSure is empty: give the counts behind the finding, or evidence Atlas can check." }
        if store.setup(for: app.id) != .ready {
            return "Analytics has no numbers for \(app.name) yet, so there is nothing a finding could rest on."
        }
        if let locale, StoreLocaleCatalog.locale(code: locale) == nil { return "“\(locale)” isn't an App Store locale code." }
        if let territory, TerritoryCatalog.standard.territory(alpha2: territory) == nil {
            return "“\(territory)” isn't an App Store territory's alpha-2 code."
        }
        return nil
    }

    static func action(area: String, locale: String?, territory: String?) throws -> FindingAction {
        switch area {
        case "storePage": .storePage(locale: locale)
        case "screenshots": .screenshots(locale: locale)
        case "pricing": .pricing(territory: territory)
        case "retention": .retention
        case "inAppTexts": .inAppTexts
        case "productPages": .productPage(name: nil)
        case "stability": .stability
        case "billing": .billing
        case "app": .appCode
        default: throw MCPToolError.invalidArgument(name: "area", expected: areas)
        }
    }

    /// Up to three {label, value, note}.
    private static func numbers(_ arguments: MCPToolArguments) throws -> [FindingNumber] {
        try (arguments.optionalArray("numbers") ?? []).prefix(3).compactMap { value in
            guard let label = value["label"]?.stringValue, let text = value["value"]?.stringValue else { return nil }
            return FindingNumber(label: label, value: text, note: value["note"]?.stringValue)
        }
    }
}
