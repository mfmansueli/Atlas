//
//  ProposeLicenseAgreementTool.swift
//  Atlas
//

import Foundation

/// `propose_license_agreement`: an assistant suggests the app's own license
/// agreement, its countries, or Apple's standard one again, as General's
/// License agreement does (`AppInformationChangeBuilder
/// .licenseAgreementChange`). It waits until the person accepts it there or
/// in Review & Push.
struct ProposeLicenseAgreementTool: MCPTool {
    private static let properties: [String: JSONValue] = [
        "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
        "text": MCPToolDefinition.string("The whole agreement in plain text with line breaks, every language in it. Leave it out to change only territories."),
        "territories": [
            "type": "array", "items": ["type": "string"],
            "description": """
            Country codes or names the agreement is for, all of them: they replace the ones it has. Leave it out for the ones \
            it has, or every country.
            """,
        ],
        "useStandard": ["type": "boolean", "description": "true: back to Apple's standard agreement. Send no text or territories with it."],
        "reason": MCPToolDefinition.why("Why, for the person."),
    ]

    let definition = MCPToolDefinition(
        name: "propose_license_agreement",
        title: "Suggest a license agreement",
        description: """
        Suggests the app's own license agreement (EULA), the countries it's for, or going back to Apple's standard one. \
        Read get_app_information with include: ["licenseAgreement"] first. Copy the text from the terms the project or \
        its site publishes: never write legal terms yourself. It has to keep Apple's minimum terms \
        (\(CustomLicenseAgreement.minimumTermsURL)). Plain text only: Apple removes HTML. Countries left out use Apple's standard \
        agreement (\(CustomLicenseAgreement.standardAgreementURL)), and with no agreement of its own the product page shows no \
        License Agreement link, so a subscription's terms then need a link in the description. It waits in Atlas until the \
        person accepts it (status "queued"); "unchanged" when the app has it already, "withdrawn" when it only takes back \
        your own suggestion. Refused while the person has a change of their own.
        """,
        inputSchema: MCPToolDefinition.schema(MCPToolDefinition.withLayers(Self.properties), required: ["appId", "reason"]),
        proposalKind: .appInformation
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let target = String(localized: "\(app.name) · License agreement", comment: "kind:other · the log of assistants' calls")
        guard context.allows(.appInformation) else { return .refused(MCPProposalKind.appInformation.refusal, target: target) }
        let reason = try arguments.string("reason")
        if let problem = AssistantTextLimits.whyRefusal(reason, field: "reason") { return .refused(problem, target: target) }
        let state: MCPLicenseAgreement
        let territories: [AppTerritory]
        do {
            state = try await MCPLicenseAgreement.load(app, in: context)
            territories = try await context.workspace.services.appInformation.storeTerritories()
        } catch {
            throw MCPToolError.unavailable(String(
                localized: "Couldn’t read \(app.name)’s license agreement: \(error.localizedDescription)", comment: "kind:error · read by an assistant"
            ))
        }
        if let theirs = state.queued, theirs.source != context.source {
            return .refused(String(
                localized: "The person’s “\(theirs.title)” waits in Review & Push. Leave the license agreement to them.",
                comment: "kind:error · read by an assistant"
            ), target: target)
        }
        let wanted: CustomLicenseAgreement?
        switch try Self.agreement(arguments, from: state.current, among: territories.map(\.id)) {
        case let .success(agreement): wanted = agreement
        case let .failure(refusal): return .refused(refusal.reason, target: target)
        }
        let queue = context.workspace.changes
        guard var change = state.builder.licenseAgreementChange(
            from: state.live, to: wanted, everywhere: territories.count, source: context.source
        ) else {
            queue.discard(id: state.builder.licenseAgreementChangeID)
            let isWithdrawn = state.queued != nil
            return MCPToolOutcome(
                result: ["status": isWithdrawn ? "withdrawn" : "unchanged"], isError: false,
                logLines: [.init(target: target, outcome: isWithdrawn ? .proposed : .read)]
            )
        }
        if let queued = state.queued, queued.requests == change.requests {
            return MCPToolOutcome(result: ["status": "unchanged"], isError: false, logLines: [.init(target: target, outcome: .read)])
        }
        change.awaitingAcceptance = String(
            localized: "Changes what people agree to. Read it, then accept it here or in App Information.",
            comment: "kind:body · Review & Push, an assistant's license agreement"
        )
        let layers = try SuggestionLayers(details: arguments.optionalString("details") ?? reason, confidence: arguments.layers()?.confidence)
        queue.upsert(change)
        queue.attach(layers.nonEmpty, to: change.id)
        return MCPToolOutcome(
            result: ["status": "queued", "changeId": .string(change.id)], isError: false, logLines: [.init(target: target, outcome: .proposed)]
        )
    }

    /// The agreement the arguments ask for (nil: Apple's standard one), or
    /// what's wrong with them.
    private static func agreement(
        _ arguments: MCPToolArguments, from current: CustomLicenseAgreement?, among everywhere: [String]
    ) throws -> Result<CustomLicenseAgreement?, ComplianceAnswerRefusal> {
        let text = try arguments.optionalString("text")
        let places = try arguments.optionalStrings("territories")
        if try arguments.optionalBool("useStandard") == true {
            guard text == nil, places == nil else {
                return .failure(ComplianceAnswerRefusal(String(
                    localized: "useStandard goes alone: leave out text and territories.", comment: "kind:error · read by an assistant"
                )))
            }
            return .success(nil)
        }
        guard let text = text ?? current?.text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .failure(ComplianceAnswerRefusal(String(
                localized: "The app uses Apple’s standard agreement: send text with the whole agreement.", comment: "kind:error · read by an assistant"
            )))
        }
        var agreement = CustomLicenseAgreement(text: text, territoryIDs: current?.territoryIDs ?? Set(everywhere))
        guard !agreement.hasHTML else {
            return .failure(ComplianceAnswerRefusal(String(
                localized: "Apple removes HTML tags: send plain text with line breaks.", comment: "kind:error · read by an assistant"
            )))
        }
        if let places {
            let ids = places.map { ($0, MCPAppPriceAvailability.territoryID(matching: $0, among: everywhere)) }
            let unknown = ids.filter { $0.1 == nil }.map(\.0)
            guard unknown.isEmpty, !ids.isEmpty else {
                return .failure(ComplianceAnswerRefusal(ids.isEmpty
                        ? String(localized: "territories is empty. Leave it out for every country.", comment: "kind:error · read by an assistant")
                        : String(
                            localized: "App Store Connect has no \(unknown.formatted(.list(type: .or))). Send codes such as USA or BRA.",
                            comment: "kind:error · read by an assistant"
                        )))
            }
            agreement.territoryIDs = Set(ids.compactMap(\.1))
        }
        return .success(agreement)
    }
}
