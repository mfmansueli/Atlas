//
//  MCPLicenseAgreement.swift
//  Atlas
//

import Foundation

/// The app's license agreement in tool answers: `get_app_information`'s
/// `licenseAgreement`, and what `propose_license_agreement` starts from.
@MainActor
struct MCPLicenseAgreement {
    /// In `include`: the whole text, not only how it starts.
    nonisolated static let part = "licenseAgreement"
    private static let excerptLength = 300

    let builder: AppInformationChangeBuilder
    let live: LicenseAgreementContent
    /// The change waiting in Review & Push.
    let queued: PendingChange?

    /// As App Information shows it; nil is Apple's standard agreement.
    var current: CustomLicenseAgreement? { builder.licenseAgreement(live.custom, with: [queued].compactMap(\.self)) }

    static func load(_ app: StoreApp, in context: MCPToolContext) async throws -> MCPLicenseAgreement {
        // The agreement is the app's: no version's IDs are needed.
        let builder = AppInformationChangeBuilder(appID: app.id, ids: AppInformationResourceIDs(appID: app.id, appInfoID: ""))
        let live = try await context.workspace.services.appInformation.licenseAgreement(for: app)
        return MCPLicenseAgreement(builder: builder, live: live, queued: context.workspace.changes.change(id: builder.licenseAgreementChangeID))
    }

    /// `{kind, text | excerpt, length, territories, live, queued}`.
    func json(withText: Bool) -> JSONValue {
        var result = Self.json(current, withText: withText)
        if let queued {
            result["live"] = .object(Self.json(live.custom, withText: withText))
            result["queued"] = ["changeId": .string(queued.id), "by": .string(queued.source.title), "awaitsAccept": .bool(queued.awaitingAcceptance != nil)]
        }
        return .object(result)
    }

    private static func json(_ agreement: CustomLicenseAgreement?, withText: Bool) -> [String: JSONValue] {
        guard let agreement else { return ["kind": "standard"] }
        var result: [String: JSONValue] = [
            "kind": "own",
            "length": .int(agreement.text.count),
            "territories": .array(agreement.territoryIDs.sorted().map(JSONValue.string)),
        ]
        if withText { result["text"] = .string(agreement.text) } else { result["excerpt"] = .string(String(agreement.text.prefix(excerptLength))) }
        return result
    }
}
