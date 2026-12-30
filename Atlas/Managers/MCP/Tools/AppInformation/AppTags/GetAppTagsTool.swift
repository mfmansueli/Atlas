//
//  GetAppTagsTool.swift
//  Atlas
//

import Foundation

/// `get_app_tags`: the labels Apple gave the app, whether each one shows,
/// and what already waits for the person. Whether hiding one would leave
/// none is said per tag, so an assistant doesn't suggest it.
struct GetAppTagsTool: MCPTool {
    let definition = MCPToolDefinition(
        name: "get_app_tags",
        title: "Read App Tags",
        description: """
        Reads an app's App Tags in Atlas (App Information's second page): the short labels Apple makes from the \
        English (U.S.) texts and may show in search and on the product page, in the United States only. Apple decides \
        which tags an app has: nobody can add or rename one, only hide it or show it again. Each tag has its name, \
        shown (with what's queued in Review & Push counted), live (App Store Connect's, where it differs), queued, and \
        canHide (false for the last one shown, counting open suggestions: an app is never left without tags). \
        suggestions lists the open ones. Suggest hiding one with propose_app_tag only when the app doesn't do what the \
        tag says; Apple gives no numbers about tags, so never because of how one performs. Tags belong to no version: \
        they're never locked. Apple can change them when the English (U.S.) texts change.
        """,
        inputSchema: MCPToolDefinition.schema(
            ["appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps.")],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let content: AppTagsContent
        do {
            content = try await context.workspace.services.appInformation.appTags(for: app, appInfoID: nil)
        } catch {
            throw MCPToolError.unavailable(String(
                localized: "Couldn’t read \(app.name)’s tags: \(error.localizedDescription)", comment: "kind:other · for the assistant"
            ))
        }
        context.workspace.changes.noteAppTags(content.tags, for: app.id)
        let table = AppTagsTable(
            builder: AppInformationChangeBuilder(appID: app.id, ids: AppInformationResourceIDs(appID: app.id, appInfoID: "")),
            tags: content.tags,
            changes: context.workspace.changes.changes(for: app.id)
        )
        let open = context.workspace.suggestions?.open(for: app.id, scope: .appInformation(.appTags)) ?? []
        let result: JSONValue = [
            "appId": .string(app.id),
            "app": .string(app.name),
            "storefront": "United States",
            "shown": .int(table.shown.count),
            "tags": .array(table.rows.map { Self.entry(for: $0, in: table, open: open) }),
            "suggestions": .array(open.map(\.mcpJSON)),
        ]
        return .read(result, target: "\(app.name) · \(AppInformationPage.appTags.title)")
    }

    private static func entry(for tag: AppTag, in table: AppTagsTable, open: [FieldSuggestion]) -> JSONValue {
        var entry: [String: JSONValue] = [
            "name": .string(tag.name),
            "shown": .bool(tag.isShown),
            "queued": .bool(table.isPending(tag.id)),
            "canHide": .bool(MCPAppTagCheck(table: table, open: open).canHide(tag.name)),
        ]
        if let live = table.tags.first(where: { $0.id == tag.id })?.isShown, live != tag.isShown { entry["live"] = .bool(live) }
        return .object(entry)
    }
}
