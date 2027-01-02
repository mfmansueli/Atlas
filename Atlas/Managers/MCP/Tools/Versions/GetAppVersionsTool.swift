//
//  GetAppVersionsTool.swift
//  Atlas
//

import Foundation

/// `get_app_versions`: an app's App Store versions per platform with their
/// builds, whether a new one can be created, the number Atlas would
/// suggest, and one waiting in Review & Push.
struct GetAppVersionsTool: MCPTool {
    let definition = MCPToolDefinition(
        name: "get_app_versions",
        title: "Read the app's versions",
        description: """
        Returns an app's App Store versions per platform (IOS, MAC_OS, VISION_OS, TV_OS): each version's number and \
        state, the latest number, whether a new version can be created (App Store Connect has one version in \
        progress per platform: not until the current one is released), the number Atlas suggests next, a new \
        version already waiting in Review & Push, and `next`: the version texts and suggestions are for, wherever it \
        is (Not started, Started in Atlas, Queued in Review & Push, or App Store Connect's own state). Each version \
        has its `builds` uploaded for that number and platform, newest first (id, buildNumber, \
        processingState PROCESSING/VALID/FAILED/INVALID, uploaded, expired, attached, usesNonExemptEncryption), and `attachedBuild`, \
        the one App Store Connect has attached to it (null when none); `buildsError` when they couldn't be read. An editable version also has \(MCPBuildUploads.help) An attached build's encryption answer is \
        get_export_compliance's and propose_export_compliance's. Propose a version with propose_app_version; attaching a build and \
        submitting are the person's. get_listing, get_app_information, propose_listing_text and suggest_fields work on `next` when `version` is left \
        out, before App Store Connect has it too.
        """,
        inputSchema: MCPToolDefinition.schema(
            ["appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps.")],
            required: ["appId"]
        ),
        proposalKind: nil
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let versions = try await MCPAppVersions.load(app, in: context).loadingBuilds(in: context)
        let result: JSONValue = [
            "app": ["appId": .string(app.id), "name": .string(app.name)],
            "platforms": .array(versions.platforms.map(versions.json(for:))),
        ]
        return .read(result, target: String(localized: "\(app.name) · Versions"))
    }
}
