//
//  ProposeNominationTool.swift
//  Atlas
//

import Foundation

/// `propose_nomination`: an assistant's new featuring nomination, or
/// changes to one that isn't archived. Checked like the person's own (a type, name,
/// description and start date that hasn't passed; links only in
/// Materials), it waits in Nominations as "Suggested by <client>" until the
/// person accepts it; then its Create or Update row is in Review & Push.
/// Apple keeps a submitted one's type and apps. Nothing is submitted: that's always the person's step.
struct ProposeNominationTool: MCPTool {
    var store = NominationsStore.shared
    var now: () -> Date = { .now }

    private static let properties: [String: JSONValue] = MCPToolDefinition.withLayers([
        "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
        "nominationId": MCPToolDefinition.string("A draft's or submitted nomination's id from get_nominations, to change it; left out for a new one."),
        "name": MCPToolDefinition.string("What the editors read first, at most 60 characters, e.g. Lumen 2.0: Mood Calendar."),
        "type": [
            "type": "string", "enum": ["APP_LAUNCH", "APP_ENHANCEMENTS", "NEW_CONTENT"],
            "description": "APP_LAUNCH for a new app, APP_ENHANCEMENTS for new features, NEW_CONTENT for an event or season.",
        ],
        "description": MCPToolDefinition.string(
            "What's new, who it's for and why now, in plain sentences, at most 1,000 characters. No links: Apple refuses them here."
        ),
        "publishStartDate": MCPToolDefinition.string("The first day it's on the App Store, e.g. 2027-02-02: not passed. Apple suggests weeks ahead."),
        "publishEndDate": MCPToolDefinition.string("Optional: the last day, after the start; an empty string clears it."),
        "deviceFamilies": [
            "type": "array", "items": ["type": "string", "enum": .array(NominationDevice.allCases.map { .string($0.rawValue) })],
            "description": "Where people can use it.",
        ],
        "locales": ["type": "array", "items": ["type": "string"], "description": "App Store Connect locale codes, e.g. en-US."],
        "territories": [
            "type": "array", "items": ["type": "string"],
            "description": "Optional territory codes (USA, BRA…); every country or region when left out or empty.",
        ],
        "launchInSelectMarketsFirst": ["type": "boolean", "description": "It starts in a few countries before the rest."],
        "preOrderEnabled": ["type": "boolean", "description": "People can order it before the start date."],
        "inAppEventIds": ["type": "array", "items": ["type": "string"], "description": "Linked In-App Events' ids, from get_in_app_events, at most 25."],
        "supplementalMaterialsUris": [
            "type": "array", "items": ["type": "string"],
            "description": "Links to a video, deck or mockups (https://…), at most 5: Apple takes links, not files.",
        ],
        "notes": MCPToolDefinition.string("Optional notes for the editorial team, at most 500 characters."),
        "otherAppIds": [
            "type": "array", "items": ["type": "string"],
            "description": "Up to 9 other apps of the account it covers (ids from list_apps); the app itself is always in.",
        ],
        "why": MCPToolDefinition.why("Why nominate this now, e.g. how far ahead it starts."),
        "evidence": ["type": "array", "items": ["type": "string"], "description": "Where it comes from, e.g. CHANGELOG.md — 2.0: Mood Calendar."],
    ])

    let definition = MCPToolDefinition(
        name: "propose_nomination",
        title: "Propose a featuring nomination",
        description: """
        Proposes a featuring nomination for an app (what Apple's editors read about a launch, new features or new \
        content, weeks ahead), or changes to a draft or a submitted one with nominationId (only what you send changes; \
        Apple keeps a submitted one's type and apps). A new one needs \
        name, type, description and publishStartDate. It waits in Atlas's Nominations as a suggestion from you (status \
        "queued"); once the person accepts it, it's a draft and its row is in Review & Push. You can't submit: ask \
        with propose_nomination_submit, and the person confirms and pushes. Anything Apple would refuse is refused \
        with the reasons (status "refused"): a missing field, a start date that has passed, a link in the \
        description (links go in supplementalMaterialsUris), a text or list over Apple's limits, unknown events, apps, \
        locales or territories, or an archived nomination. Never promise featuring: Apple doesn't say which nominations it picks.
        """,
        inputSchema: MCPToolDefinition.schema(Self.properties, required: ["appId", "why"]),
        proposalKind: .storeText
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let why = try arguments.string("why").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !why.isEmpty else { throw MCPToolError.invalidArgument(name: "why", expected: String(localized: "one sentence the person can check")) }
        let nominationID = try arguments.optionalString("nominationId")
        var target = String(localized: "\(app.name) · Nominations · new", comment: "kind:other")
        guard context.allows(.storeText) else { return .refused(MCPProposalKind.storeText.refusal, target: target) }
        let model = await MCPNominations.load(app, store: store, in: context, now: now())
        var base = NominationContent(appIDs: [app.id])
        var submitted: NominationContent?
        if let nominationID {
            guard let draft = model.nomination(nominationID) else {
                return .refused(String(localized: "No nomination “\(nominationID)” includes \(app.name). Read get_nominations for the ids.", comment: "kind:error"), target: target)
            }
            target = String(localized: "\(app.name) · Nominations · \(draft.displayName)", comment: "kind:other")
            guard draft.isEditable else {
                return .refused(String(localized: "“\(draft.displayName)” is archived: it can’t change.", comment: "kind:error"), target: target)
            }
            base = draft.content
            if draft.state == .submitted { submitted = model.remote(nominationID)?.content ?? draft.content }
        }
        let parsed = try Self.content(from: arguments, over: base, model: model)
        if nominationID == nil { target = String(localized: "\(app.name) · Nominations · \(parsed.content.trimmedName)", comment: "kind:other") }
        let reasons = parsed.content.problems(now: now(), submitted: submitted) + parsed.problems + Self.locked(parsed.content, submitted: submitted)
        guard reasons.isEmpty else {
            let result: JSONValue = ["status": "refused", "reasons": .array(reasons.map(JSONValue.string))]
            return MCPToolOutcome(result: result, isError: false, logLines: [.init(target: target, outcome: .refused, reason: reasons.joined(separator: " "))])
        }
        if nominationID != nil, parsed.content == base {
            return MCPToolOutcome(result: ["status": "unchanged"], isError: false, logLines: [.init(target: target, outcome: .read)])
        }
        let proposal = try NominationProposal(
            id: "nomination-proposal-\(UUID().uuidString.lowercased())",
            nominationID: nominationID,
            content: parsed.content,
            evidence: AssistantEvidence(
                client: context.clientName, summary: parsed.content.trimmedName, why: why,
                evidence: arguments.optionalStrings("evidence") ?? [], layers: arguments.layers()
            ),
            receivedAt: now()
        )
        let replaced = store.add(proposal, for: app.id)
        let result = queued(proposal, replacedOne: !replaced.isEmpty, base: base, isSubmitted: submitted != nil)
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }

    /// The answer to a proposal that waits for the person.
    private func queued(_ proposal: NominationProposal, replacedOne: Bool, base: NominationContent, isSubmitted: Bool) -> [String: JSONValue] {
        let client = proposal.evidence.client
        var result: [String: JSONValue] = [
            "status": "queued",
            "proposalId": .string(proposal.id),
            "replacedYourEarlierSuggestion": .bool(replacedOne),
            "showsIn": .string(proposal.nominationID == nil
                ? "Nominations → top of Drafts, “Suggested by \(client)”"
                : "Nominations → the nomination's page, “Suggested by \(client)”"),
            "note": isSubmitted ? """
            It waits for the person: once they accept it, its row is in Review & Push, and Apple's editors have the \
            changes once they push.
            """ : """
            It waits for the person: once they accept it, it's a draft with its row in Review & Push, and nothing reaches \
            App Store Connect until they push. Submitting is theirs: ask with propose_nomination_submit.
            """,
        ]
        let days = proposal.content.daysUntilStart(now: now()) ?? 0
        if !isSubmitted, days < NominationNeed.closeDays {
            result["warning"] = .string(String(
                localized: "It starts in \(days) days: Apple suggests nominating a few weeks ahead. It can still be submitted.", comment: "kind:other"
            ))
        }
        if proposal.nominationID != nil {
            result["changes"] = .array(proposal.content.changedFields(from: base).map { .string($0.rawValue) })
        }
        return result
    }

    /// Why a submitted nomination can't take `content`: another type, or
    /// other apps.
    private static func locked(_ content: NominationContent, submitted: NominationContent?) -> [String] {
        guard let submitted else { return [] }
        return content.changedFields(from: submitted).filter { $0.isLocked(in: .submitted) }.map { field in
            String(localized: "\(field.title): Apple keeps what was submitted. Leave it out.", comment: "kind:error · e.g. “Type: Apple keeps what was submitted.”")
        }
    }
}
