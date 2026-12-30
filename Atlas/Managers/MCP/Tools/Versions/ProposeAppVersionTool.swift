//
//  ProposeAppVersionTool.swift
//  Atlas
//

import Foundation

/// `propose_app_version`: a new App Store version, queued in Review & Push
/// as "Create version 1.5", the assistant's, like the New Version sheet
/// queues it. App Store Connect creates it when the person pushes; until
/// then they can discard it. A later proposal for the same platform
/// replaces the assistant's own, never one the person asked for. A next
/// version already started with texts takes the proposed number and keeps
/// them.
struct ProposeAppVersionTool: MCPTool {
    let definition = MCPToolDefinition(
        name: "propose_app_version",
        title: "Propose a new app version",
        description: """
        Proposes a new App Store version: versionString (one to three whole numbers, higher than the latest, e.g. \
        the project's MARKETING_VERSION), platform (IOS, MAC_OS, VISION_OS or TV_OS; IOS when left out and the app \
        has it), and a reason with evidence. It's queued in Review & Push (status "queued") and App Store Connect \
        creates it, in Prepare for Submission, when the person pushes. You don't need it to write texts: the first \
        text for the next version starts it with the number after the latest. Propose one when the project says \
        another number, or for a version without new texts; what's written for the next version already keeps. Its \
        texts can be written in the same task, before it exists, with get_listing, get_app_information, \
        propose_listing_text and suggest_fields (What's New, description, keywords, App Review notes…). They wait \
        with it, go into it right after it's created, and are discarded with it. "unchanged" means it's already \
        queued; "refused" says why, e.g. a version still in progress on that platform.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "versionString": MCPToolDefinition.string("e.g. 1.5"),
                "platform": MCPToolDefinition.string("IOS, MAC_OS, VISION_OS or TV_OS."),
                "reason": MCPToolDefinition.why("Why this number, in a sentence the person can check."),
                "evidence": ["type": "array", "items": ["type": "string"], "description": "e.g. Lumen.xcodeproj — MARKETING_VERSION = 1.5"],
            ]),
            required: ["appId", "versionString"]
        ),
        proposalKind: .storeText
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let versions = try await MCPAppVersions.load(app, in: context)
        let platform: String
        if let name = try arguments.optionalString("platform") {
            guard let known = MCPAppVersions.platform(named: name) else {
                throw MCPToolError.invalidArgument(name: "platform", expected: String(localized: "IOS, MAC_OS, VISION_OS or TV_OS"))
            }
            platform = known
        } else {
            platform = versions.platforms.first ?? StorePageVersion.iOSPlatform
        }
        let version = try NewAppVersion(versionString: arguments.string("versionString"), platform: platform)
        let target = String(localized: "\(app.name) · Version \(version.versionString) · \(version.platformTitle)")
        let refuse = { (reason: String) in
            let result: JSONValue = ["status": "refused", "versionString": .string(version.versionString), "reason": .string(reason)]
            return MCPToolOutcome(result: result, isError: false, logLines: [.init(target: target, outcome: .refused, reason: reason)])
        }
        if let draft = context.workspace.changes.draft(for: app.id, platform: platform), !draft.isCreated {
            if draft.version == version, draft.isRequested {
                let result: JSONValue = ["status": "unchanged", "changeId": .string(draft.changeID), "versionString": .string(version.versionString)]
                return MCPToolOutcome(result: result, isError: false, logLines: [.init(target: target, outcome: .read)])
            }
            if draft.version != version, let refusal = Self.refusal(over: draft, in: versions, source: context.source) { return refuse(refusal) }
        }
        if let problem = NewAppVersionRules.problem(for: version, in: versions.versions) {
            return refuse(problem.message)
        }
        let evidence = try arguments.optionalStrings("evidence") ?? []
        let layers = try arguments.layers()
        let reason = try [arguments.optionalString("reason"), evidence.isEmpty ? nil : evidence.joined(separator: "; ")]
            .compactMap(\.self)
            .joined(separator: " ")
        let change = NewAppVersionChangeBuilder(appID: app.id).change(
            for: version,
            showsPlatform: versions.platforms.count > 1,
            source: context.source,
            reason: reason
        )
        context.workspace.changes.upsert(change)
        context.workspace.changes.attach(layers, to: change.id)
        let result: JSONValue = [
            "status": "queued",
            "changeId": .string(change.id),
            "versionString": .string(version.versionString),
            "platform": .string(platform),
            "note": .string("""
            It waits in Review & Push until the person pushes; App Store Connect then creates it in Prepare for \
            Submission. Write its texts now with get_listing, propose_listing_text, get_app_information and \
            suggest_fields: they go into it right after it's created.
            """),
        ]
        return MCPToolOutcome(result: result, isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }

    /// Why `source` can't give a next version that's already there another
    /// number: someone else asked for it, or gave it a number of their own.
    /// The number Atlas started it with is nobody's choice.
    private static func refusal(over draft: StoreVersionDraft, in versions: MCPAppVersions, source: ChangeSource) -> String? {
        let number = draft.version.versionString
        let platform = draft.version.platformTitle
        if draft.isRequested {
            guard draft.source != source else { return nil }
            return String(localized: "\(draft.source.title) already queued version \(number) for \(platform) in Review & Push.")
        }
        guard number != NewAppVersionRules.suggestedNumber(on: draft.platform, in: versions.versions) else { return nil }
        return String(
            localized: "The person already started version \(number) for \(platform) in Atlas. Write for \(number), or ask them to change its number.",
            comment: "kind:error · an assistant proposed another number for a version the person numbered"
        )
    }
}
