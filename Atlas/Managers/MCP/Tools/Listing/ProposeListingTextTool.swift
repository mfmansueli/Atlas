//
//  ProposeListingTextTool.swift
//  Atlas
//

import Foundation

/// `propose_listing_text`: an assistant's text for store-listing fields,
/// validated like an edit in the Store Page and queued for review, one field
/// or a batch at a time. Over-limit text and read-only fields are refused
/// with the reason; a field the person changed too keeps both versions.
struct ProposeListingTextTool: MCPTool {
    let definition = MCPToolDefinition(
        name: "propose_listing_text",
        title: "Propose store text",
        description: """
        Proposes text for store-listing fields of an app's next version. When App Store Connect has none yet, the \
        first text starts it: "Create version" joins Review & Push with it, Atlas creates the version when the person \
        pushes, then writes the texts into it. Send one field with locale, field and text, or \
        several with proposals: [{locale, field, text}]. Each proposal is checked like a manual edit: over the \
        limit, not an https URL, a locale the app doesn't have or a read-only field is refused with the reason \
        (status "refused"); fix it and propose again. Text App Review would reject is refused too, with issues \
        [{kind, guideline, phrases}]: pricing such as “free”, prices, discounts or trials (2.3.7), other platforms \
        (2.3.10), other apps' names or unverifiable claims in the name, subtitle or keywords (2.3.7), beta or demo \
        (2.2), placeholders (2.1), “coming soon” (2.3) or “For Kids” (2.3.8); get_listing's storeTextRules has them \
        all. “For Kids” is taken when the app has a Kids age band, and words already in the app's approved name \
        are taken in the name and subtitle. A description that drops the Terms of Use (EULA) or Privacy Policy \
        link the current one has is refused too (code "drops_link"): keep the link. \
        Accepted proposals are queued for the person to review in Atlas (status "queued"); nothing reaches App Store Connect until they push. Fields: \
        \(ListingField.mcpNames.joined(separator: ", ")). For another number than the one \
        get_listing shows, propose it with propose_app_version first. Pass `version` with the one on the App Store to \
        change its promotionalText, the only text Apple lets change there: people see it right after the push. \
        To add a language the App Store page doesn't have, name it in addLanguages and send its texts (name and \
        description at least) in the same call: its page waits in Review & Push until the person accepts it, and is \
        created when they push. platform (ios, macos, visionos, tvos) writes another platform's version. \
        \(MCPToolDefinition.translationText)
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withConfidence([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "version": MCPToolDefinition.string(
                    "A version, e.g. 1.2. Leave it out for the next one; the one on the App Store takes only promotionalText."
                ),
                "platform": MCPStorePlatform.schema,
                "addLanguages": [
                    "type": "array", "items": ["type": "string"],
                    "description": "Locale codes of languages to add to the App Store page, with their texts in proposals.",
                ],
                "locale": MCPToolDefinition.string("An App Store Connect locale code, e.g. de-DE."),
                "field": MCPToolDefinition.string("The field, e.g. subtitle or whatsNew."),
                "text": MCPToolDefinition.string("The proposed text, within the field's limit."),
                "proposals": [
                    "type": "array",
                    "description": "Several proposals at once, instead of locale, field and text.",
                    "items": MCPToolDefinition.schema(
                        MCPToolDefinition.withConfidence([
                            "locale": MCPToolDefinition.string("An App Store Connect locale code."),
                            "field": MCPToolDefinition.string("The field."),
                            "text": MCPToolDefinition.string("The proposed text."),
                        ], gloss: true),
                        required: ["locale", "field", "text"]
                    ),
                ],
            ], gloss: true),
            required: ["appId"]
        ),
        proposalKind: .storeText
    )

    /// One field's proposed text.
    private struct Proposal {
        var locale: String
        var field: ListingField
        var text: String
        var layers: SuggestionLayers?

        /// `call`: the call's layers, for a batch item without its own.
        init(_ arguments: MCPToolArguments, call: SuggestionLayers? = nil) throws {
            locale = try arguments.string("locale")
            layers = try arguments.layers(over: call)
            let name = try arguments.string("field")
            guard let field = ListingField.matching(name) else {
                throw MCPToolError.invalidArgument(name: "field", expected: String(localized: "one of \(ListingField.mcpNames.joined(separator: ", "))"))
            }
            self.field = field
            text = try arguments.string("text")
            if let refusal = MCPNaturalCheck.refusal(layers, for: field) {
                throw MCPToolError.invalidArgument(name: "natural", expected: String(localized: "a text the field takes (\(refusal))"))
            }
            if field == .keywords, let refusal = KeywordReasonCheck.refusal([layers?.details]) {
                throw MCPToolError.invalidArgument(
                    name: "details", expected: String(localized: "about what was counted (\(refusal))", comment: "kind:other · an assistant's details for keywords")
                )
            }
        }
    }

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let batch = try arguments.optionalArray("proposals")
        let callLayers = try arguments.layers()
        let proposals = try batch.map { items in
            try items.map { item in
                guard let object = item.objectValue else {
                    throw MCPToolError.invalidArgument(name: "proposals", expected: String(localized: "a list of {locale, field, text} objects"))
                }
                return try Proposal(MCPToolArguments(object), call: callLayers)
            }
        } ?? [Proposal(arguments)]

        var draft = try await MCPListingDraft.load(
            app: arguments.string("appId"), version: arguments.optionalString("version"), platform: arguments.optionalString("platform"),
            reach: .live, in: context.workspace
        )
        try draft.addLanguages(arguments.optionalStrings("addLanguages") ?? [])
        // What the app may say ("For Kids" in the Kids Category, its approved
        // name's words) isn't refused; a description that drops its Terms of
        // Use or Privacy Policy link is.
        let allowance = await StoreTextGuidelineAllowance.load(
            for: draft.app,
            listing: draft.listing,
            readsAgeRating: StoreTextGuidelineAllowance.needsAgeRating(proposals.map { ($0.text, $0.field) }),
            services: context.workspace.services
        )
        let linkRefusals = proposals.map { Self.droppedLinks($0, in: draft.listing) }
        let outcomes = Self.propose(proposals, skipping: linkRefusals, into: &draft, allowance: allowance, client: context.clientName)
        let changeIDs = draft.commit(to: context.workspace.changes)
        draft.holdAddedLanguages(in: context.workspace.changes)

        var results: [JSONValue] = []
        var logLines: [MCPToolOutcome.LogLine] = []
        var settled: [ListingProposalOutcome] = []
        var linkRefused = 0
        for (index, proposal) in proposals.enumerated() {
            if let reason = linkRefusals[index] {
                linkRefused += 1
                results.append(Self.linkRefusal(proposal, reason: reason))
                logLines.append(MCPToolOutcome.LogLine(target: draft.target(locale: proposal.locale, field: proposal.field), outcome: .refused, reason: reason))
                continue
            }
            guard let proposed = outcomes[index] else { continue }
            let changeID = StoreLocaleCatalog.locale(code: proposal.locale).flatMap { changeIDs[ListingFieldKey($0, proposal.field)] }
            // Proposed back to App Store Connect's text: nothing stays queued.
            let outcome = proposed.isQueued && changeID == nil ? .unchanged : proposed
            if let changeID, outcome.isQueued { context.workspace.changes.attach(proposal.layers, to: changeID) }
            settled.append(outcome)
            results.append(Self.result(proposal, outcome: outcome, changeID: changeID))
            logLines.append(Self.logLine(proposal, outcome: outcome, target: draft.target(locale: proposal.locale, field: proposal.field)))
        }
        guard batch != nil || !draft.addedLanguages.isEmpty else { return MCPToolOutcome(result: results[0], isError: false, logLines: logLines) }
        var summary: [String: JSONValue] = [
            "results": .array(results),
            "queued": .int(settled.count(where: \.isQueued)),
            "refused": .int(settled.count(where: \.isRefused) + linkRefused),
        ]
        if !draft.addedLanguages.isEmpty {
            summary["addedLanguages"] = .array(draft.addedLanguages.map { .string($0.code) })
            summary["note"] = "Each added language's page waits in Review & Push until the person accepts it."
        }
        return MCPToolOutcome(result: .object(summary), isError: false, logLines: logLines)
    }

    /// Each proposal into the draft with `allowance` bound; nil for one
    /// refused for its links.
    private static func propose(
        _ proposals: [Proposal],
        skipping linkRefusals: [String?],
        into draft: inout MCPListingDraft,
        allowance: StoreTextGuidelineAllowance,
        client: String
    ) -> [ListingProposalOutcome?] {
        StoreTextGuidelineAllowance.$current.withValue(allowance) {
            zip(proposals, linkRefusals).map { proposal, refusal -> ListingProposalOutcome? in
                refusal == nil ? draft.propose(proposal.text, for: proposal.field, locale: proposal.locale, by: client) : nil
            }
        }
    }

    /// The refusal of a description that drops the Terms of Use or Privacy
    /// Policy link the current one has (`StoreTextKeptLinks`), or nil.
    private static func droppedLinks(_ proposal: Proposal, in listing: StoreListing) -> String? {
        guard proposal.field == .description, let locale = StoreLocaleCatalog.locale(code: proposal.locale), listing.contains(locale) else {
            return nil
        }
        let current = listing.draft(.description, in: locale)
        return StoreTextKeptLinks.refusal(StoreTextKeptLinks.dropped(from: "\(current.remote)\n\(current.local)", in: proposal.text))
    }

    private static func linkRefusal(_ proposal: Proposal, reason: String) -> JSONValue {
        [
            "locale": .string(proposal.locale),
            "field": .string(proposal.field.rawValue),
            "status": "refused",
            "code": "drops_link",
            "reason": .string(reason),
        ]
    }

    private static func result(_ proposal: Proposal, outcome: ListingProposalOutcome, changeID: PendingChange.ID?) -> JSONValue {
        var result: [String: JSONValue] = ["locale": .string(proposal.locale), "field": .string(proposal.field.rawValue)]
        switch outcome {
        case .queued:
            result["status"] = "queued"
            result["changeId"] = changeID.map(JSONValue.string) ?? .null
        case .conflict:
            result["status"] = "queued"
            result["changeId"] = changeID.map(JSONValue.string) ?? .null
            result["note"] = "The person changed this field too. Both versions wait in Review & Push, where they pick one."
        case .unchanged:
            result["status"] = "unchanged"
            result["note"] = "That's already the field's text in App Store Connect or in review; nothing new was queued."
        case let .refused(refusal):
            result["status"] = "refused"
            result["reason"] = .string(reason(for: refusal))
            if case let .overLimit(count, _) = refusal {
                result["count"] = .int(count)
                result["limit"] = proposal.field.limitJSON
            }
            if case let .guidelines(issues) = refusal {
                result["issues"] = .array(issues.map(\.json))
            }
        }
        return .object(result)
    }

    private static func logLine(_: Proposal, outcome: ListingProposalOutcome, target: String) -> MCPToolOutcome.LogLine {
        switch outcome {
        case .queued, .conflict: MCPToolOutcome.LogLine(target: target, outcome: .proposed)
        case .unchanged: MCPToolOutcome.LogLine(target: target, outcome: .read)
        case let .refused(refusal): MCPToolOutcome.LogLine(target: target, outcome: .refused, reason: reason(for: refusal))
        }
    }

    /// The refusal as the assistant and the activity log read it, with what
    /// to do next.
    private static func reason(for refusal: ListingProposalRefusal) -> String {
        switch refusal {
        case .overLimit, .invalidURL, .guidelines: String(localized: "\(refusal.reason) Fix it and propose again.")
        case .unknownLocale, .localeNotInListing, .notEditable: refusal.reason
        }
    }
}
