//
//  ProposeCampaignLinkTool.swift
//  Atlas
//

import Foundation

/// `propose_campaign_link`: suggests a campaign link for one place the app
/// is shared. It waits in Analytics → Links; the person makes it there. A
/// link is only an address: nothing is sent to Apple.
struct ProposeCampaignLinkTool: MCPTool {
    var store = CampaignLinkStore.shared

    let definition = MCPToolDefinition(
        name: "propose_campaign_link",
        title: "Suggest a campaign link",
        description: """
        Suggests a campaign link for one place the app is shared (a newsletter, a post, a podcast), so Analytics can tell \
        how many downloads that place brings. name: up to 30 letters A to Z without accents, digits, spaces and plain \
        signs, e.g. "Newsletter December". pageId (from get_product_pages) opens a custom product page; leave it out for \
        the app's own page. why says why in one sentence. It waits in Analytics → Links; the person makes and copies the \
        link, and nothing is sent to Apple. A name that exists is refused: read get_campaign_links first. withdraw: true \
        takes back your suggestion of that name.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "name": MCPToolDefinition.string("The place, at most 30 characters."),
                "pageId": MCPToolDefinition.string("A product page's id from get_product_pages; leave it out for the app's page."),
                "why": MCPToolDefinition.why("Why, for the person."),
                "withdraw": ["type": "boolean", "description": "true: take back your suggestion of this name; nothing else is read."],
            ]),
            required: ["appId", "name"]
        ),
        proposalKind: .storeText
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let target = String(localized: "\(app.name) · Links", comment: "kind:other")
        guard context.allows(.storeText) else { return .refused(MCPProposalKind.storeText.refusal, target: target) }
        let given = try arguments.string("name")
        if try arguments.optionalBool("withdraw") == true { return withdraw(given, app: app, client: context.clientName, target: target) }
        if let refusal = refusal(given, app: app) { return .refused(refusal, target: target) }
        let why = try arguments.string("why")
        let layers = try arguments.layers()
        var page: ProductPage?
        if let pageID = try arguments.optionalString("pageId") {
            page = try await context.workspace.productPages(for: app).pages.first { $0.id == pageID }
            guard let page, let option = CampaignLinkPageOption(page) else {
                throw MCPToolError.notFound(String(
                    localized: "\(app.name) has no product page “\(pageID)” with a link. Use the ids get_product_pages lists.", comment: "kind:error"
                ))
            }
            suggest(given, page: option.page, why: why, layers: layers, app: app, client: context.clientName)
        } else {
            suggest(given, page: nil, why: why, layers: layers, app: app, client: context.clientName)
        }
        var result: [String: JSONValue] = [
            "status": "suggested",
            "name": .string(CampaignLinkName.cleaned(given)),
            "note": "It waits in Analytics → Links; the person makes and copies the link.",
        ]
        if let page, CampaignLinkPageOption(page)?.isLive == false {
            result["pageNote"] = "The page isn't on the App Store: until it is, the link opens the default page."
        }
        if store.providerNumber(for: context.workspace.linkAccount()) == nil { result["providerNumber"] = .string(MCPCampaignLinks.providerNote) }
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }

    /// Why the name can't be a link's; nil when it can.
    private func refusal(_ given: String, app: StoreApp) -> String? {
        let trimmed = given.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return String(localized: "The link needs a name.", comment: "kind:error") }
        guard trimmed.count <= CampaignLinkName.limit else {
            return String(localized: "The name is \(trimmed.count) characters; Apple takes at most \(CampaignLinkName.limit).", comment: "kind:error")
        }
        if let problem = CampaignLinkName.problem(CampaignLinkName.cleaned(given)) { return problem }
        guard store.links(for: app.id).link(named: given) == nil else {
            return String(localized: "\(app.name) has a link named “\(trimmed)” already.", comment: "kind:error")
        }
        return nil
    }

    private func suggest(_ name: String, page: CampaignLinkPage?, why: String, layers: SuggestionLayers?, app: StoreApp, client: String) {
        let suggestion = CampaignLinkSuggestion(name: CampaignLinkName.cleaned(name), page: page, why: why, client: client, layers: layers)
        store.suggest(suggestion, for: app)
    }

    private func withdraw(_ name: String, app: StoreApp, client: String, target: String) -> MCPToolOutcome {
        let key = CampaignLinkName.key(name)
        let own = store.links(for: app.id).suggestions.first { CampaignLinkName.key($0.name) == key && $0.client == client }
        guard let own else {
            return .refused(String(localized: "No suggestion of yours has this name.", comment: "kind:error"), target: target)
        }
        store.removeSuggestion(own.id, for: app.id)
        return MCPToolOutcome(result: ["status": "withdrawn"], isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }
}
