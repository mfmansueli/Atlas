//
//  ProposeTemplateTool.swift
//  Atlas
//

import Foundation

/// `propose_template`: a template revision as operations on dotted paths,
/// with the version it's based on. Checked like an edit in the template
/// editor; queued in the app's Proposals sheet, never applied until the
/// person accepts it.
struct ProposeTemplateTool: MCPTool {
    let definition = MCPToolDefinition(
        name: "propose_template",
        title: "Propose template revision",
        description: """
        Proposes a revision of an app's screenshot template as operations on the dotted paths get_template \
        returns, e.g. {op: "replace", path: "caption.headline.size", value: 104}, based on the version you read. \
        Refused for unknown paths, values out of range, and a fallback font that can't draw its script; the \
        reason names each. When queued, it waits in Atlas's Proposals sheet until the person accepts it \
        as the next version, and the result's stress lists how the stress locales (primary, longest, right to \
        left, CJK) fit across every slot with it. Check captions with measure_caption first. Besides the \
        fields get_template shows, a template may set device.tilt {rz, ry, rx} in degrees, device.dx/dy, \
        device.top (pin the phone's top edge, a fraction of the height), device.empty "black" (a switched-off \
        screen without a capture), device.pair {dx, top} (the phone behind on a slot whose layout is "pair": \
        its own capture in front, the slot before it's behind), caption.placement below, \
        caption.headline.upper/italic/shadow/tight (box sized to each language's lines)/emph {on: first|last, \
        weight, font, italic}/mark {color, pad, rot, radius}, caption.subhead.italic and deco (shapes, \
        laurels, badges, and art props: controller, chess, dice, person, underline, asterisk, arrow, corner, \
        pointer, star, white and in front unless color or z says otherwise, each with optional anchor \
        cap|l1end, avoid down|squeeze|hide, span (the slot a figure continues on) and off); a null value \
        removes one. slots.<i>.layout is standard, hero or \
        pair. A slot override may also replace the whole bg. Laurels and badges show a rating: use the \
        app's real App Store rating, which Atlas checks before every push. Instead of ops, restoreVersion: N \
        proposes going back to version N of get_template's history, and starter (one of get_template's starters) \
        proposes switching to that starter template; captions and captures stay, and either is accepted as the next \
        version like any proposal.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "basedOnVersion": ["type": "integer", "description": "The template version you read with get_template."],
                "ops": [
                    "type": "array",
                    "description": "The changes, each {op: \"replace\", path, value}.",
                    "items": [
                        "type": "object",
                        "properties": ["op": ["type": "string"], "path": ["type": "string"], "value": [:]],
                        "required": ["path", "value"],
                    ],
                ],
                "reason": MCPToolDefinition.why("Why, for the person before accepting."),
                "title": MCPToolDefinition.string("A short title, e.g. Smaller headline, hyphenation on."),
                "restoreVersion": ["type": "integer", "description": "Instead of ops: go back to this version from get_template's history."],
                "starter": [
                    "type": "string", "enum": .array(TemplateStarter.allCases.map { .string($0.rawValue) }),
                    "description": "Instead of ops: switch to this starter template, keeping captions and captures.",
                ],
            ]),
            required: ["appId", "reason"]
        ),
        proposalKind: .screenshots
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        var draft = try await MCPScreenshotsDraft.load(app: arguments.string("appId"), in: context.workspace)
        let target = draft.target
        let reason = try arguments.string("reason")
        if let whole = try Self.wholeTemplate(arguments, in: draft) {
            return try await proposeWhole(whole, reason: reason, arguments: arguments, draft: &draft, context: context)
        }
        let operations = try TemplateOperation.mcpOperations(from: .array(arguments.array("ops")), argument: "ops")
        guard let basedOn = arguments.values["basedOnVersion"]?.intValue else {
            throw MCPToolError.invalidArgument(name: "basedOnVersion", expected: String(localized: "a version number"))
        }
        _ = try draft.template()
        guard let history = draft.document.history, let base = history.version(basedOn)?.template else {
            let current = draft.document.history?.currentNumber ?? 0
            return .refused(String(localized: "There’s no template v\(basedOn); the current version is v\(current). Read it with get_template."), target: target)
        }
        guard !operations.isEmpty else { return .refused(String(localized: "The proposal has no operations."), target: target) }
        let proposed: ScreenshotTemplate
        switch draft.applier.applying(operations, to: base) {
        case let .success(template): proposed = template
        case let .failure(refusals):
            let details = refusals.items.map { ["path": .string($0.path), "reason": .string($0.reason)] as JSONValue }
            return .refused(refusals.summary, target: target, details: ["refusals": .array(details)])
        }
        let proposal = try ScreenshotProposal.template(
            id: Self.newID(), client: context.clientName, receivedAt: .now,
            title: arguments.optionalString("title") ?? Self.title(for: operations), reason: reason,
            proposal: TemplateProposal(basedOn: basedOn, operations: operations), layers: arguments.layers()
        )
        draft.document.proposals.append(proposal)
        try await draft.save()
        let display = await MCPScreenshotDevices.load(for: draft, in: context.workspace).mainDisplay
        var result: [String: JSONValue] = [
            "status": "queued",
            "proposalId": .string(proposal.id),
            "stress": .array(Self.stress(of: proposed, in: draft, on: display)),
        ]
        if basedOn < history.currentNumber {
            result["stale"] = .string(String(localized: "Based on v\(basedOn), but the template is now v\(history.currentNumber). The person rebases it before accepting."))
        }
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }

    static func newID() -> String {
        "sp-" + UUID().uuidString.prefix(8).lowercased()
    }

    /// "Headline size and 3 more".
    static func title(for operations: [TemplateOperation]) -> String {
        let first = TemplateChange(path: operations[0].path, old: nil, new: operations[0].value).title
        return operations.count == 1 ? first : String(localized: "\(first) and \(operations.count - 1) more")
    }

    /// The stress locales on every slot with `template`, measured on the
    /// app's main device: each one's worst slot.
    static func stress(of template: ScreenshotTemplate, in draft: MCPScreenshotsDraft, on display: ScreenshotDisplayType) -> [JSONValue] {
        let codes = [draft.primary.code] + StressStripPlanner.longestCandidates + [StressStripPlanner.rightToLeftLocale, StressStripPlanner.cjkLocale]
        var seen: Set<String> = []
        return codes.filter { seen.insert($0).inserted }.compactMap(StoreLocaleCatalog.locale(code:)).map { locale in
            let captions = draft.document.captions
            let fits = (0..<template.slots.count).compactMap { slot -> (slot: Int, fit: CaptionFit)? in
                guard let caption = captions.caption(locale: locale.code, slot: slot) ?? captions.caption(locale: draft.primary.code, slot: slot) else {
                    return nil
                }
                return (slot, draft.layout(template, locale: locale, slot: slot, displayType: display, caption: caption).headline)
            }
            let worst = fits.first { !$0.fit.fits } ?? fits.max { $0.fit.fill < $1.fit.fill }
            var entry: [String: JSONValue] = ["locale": .string(locale.code), "fits": .bool(fits.allSatisfy(\.fit.fits))]
            if let worst {
                entry["label"] = .string(String(localized: "slot \(worst.slot + 1): \(worst.fit.label)"))
            }
            return .object(entry)
        }
    }
}
