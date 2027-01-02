//
//  ProposePageTestTool.swift
//  Atlas
//

import Foundation

/// `propose_page_test`: an assistant proposes a Product Page Optimization
/// test of the header or the search results image. It's checked like the
/// sheet checks one (one test at a time, a variant without Apple's
/// errors, languages the treatment has, a library image of a size Apple
/// takes) and waits in Review & Push's header and search card, where the
/// person opens it in “Test with Product Page Optimization…”, prefilled,
/// and creates it. Without a variant yet, Atlas asks the Autopilot run for
/// one. `action: deleteDraft` queues deleting a draft test as a change in
/// Review & Push; `action: withdraw` takes back the caller's own proposal.
/// With `versions` it's a test of the icon, screenshots and App Previews
/// (board 122), and `useVersion` and `stop` act on the running one: those
/// wait on the page test's page in Screenshots (`+Versions`).
/// Nothing reaches App Store Connect until the person does it.
struct ProposePageTestTool: MCPTool {
    var provider: MCPPageTests.Provider = MCPPageTests.provider(in:)
    var pageProvider: MCPPageTests.PageProvider = MCPPageTests.pageServices(in:)
    var suggestions: PageTestSuggestionStore = .shared
    var images: ScreenshotHandUploads = .shared
    var videos: AppPreviewUploads = .shared
    var now: @MainActor () -> Date = { .now }

    let definition = MCPToolDefinition(
        name: "propose_page_test",
        title: "Propose a Product Page Optimization test",
        description: """
        Proposes a Product Page Optimization (A/B) test of the header or the search results image, from \
        get_page_tests: name (or Atlas names it "Header: Interface vs Outcome"), placement (header or searchResults: \
        one per test), trafficProportion (percent of visitors who see the treatment, 1–100, default 50), treatment \
        (variant: the Autopilot run's variant for that placement, see testable.variant; library: images already in \
        the app's library, with assets [{locale, assetId}] from testable.library), locales (default: every language \
        the treatment has), startsTest (true starts it once made when Apple doesn't have to review it; a test with new artwork joins what's \
        ready in the person's Submit sheet instead; default false keeps a draft), and a \
        reason with evidence. It waits in Review & Push for the person, who opens it prefilled and creates it; \
        status "queued" with proposalId. With treatment variant and no variant yet, Atlas asks the run for one \
        (variant: "asked"): call next_step, design it, send it with propose_artwork_variant. Refused (status \
        "refused", code, reason) while another test isn't over (Apple runs one at a time), for a variant with \
        Apple's errors, a language the treatment lacks, or a library image that isn't processed or the right size. \
        Sending the same placement again replaces your open proposal. action: deleteDraft with testId queues \
        deleting a draft test as a change in Review & Push; \
        action: withdraw with proposalId takes back your own pending proposal. \
        To test the icon, screenshots or App Previews instead, leave placement out and send versions, 1 to 3: each with icon \
        (a name from page.testIcons), screenshots and appPreviews, lists of {device: iphone or ipad, locale (leave it out for \
        every language), fileIds}, the files sent first to get_screenshot_context's fileUploadURL and appPreviewUploadURL, in \
        Apple's sizes. What a version leaves out stays as on the page. action: useVersion with testId and versionId suggests \
        putting a version of the running test on the page for everyone, which ends the test and can't be undone; action: stop with \
        testId suggests stopping it. Results aren't in the API: suggest using a version only from what the person read in App \
        Store Connect, never from a guess. These wait in Screenshots → Page Test, where the person confirms each one.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "action": [
                    "type": "string", "enum": ["create", "deleteDraft", "useVersion", "stop", "withdraw"],
                    "description": "create (default), deleteDraft, useVersion, stop or withdraw.",
                ],
                "name": MCPToolDefinition.string("The test's name in App Store Connect, up to 64 characters."),
                "placement": ["type": "string", "enum": ["header", "searchResults"], "description": "What the test changes. Leave it out with versions."],
                "versions": ["type": "array", "items": versionSchema, "description": "1 to 3 versions of the page, instead of placement."],
                "trafficProportion": ["type": "integer", "description": "Percent of visitors who see the treatment, 1–100."],
                "treatment": ["type": "string", "enum": ["variant", "library"], "description": "Where the treatment's image comes from."],
                "assets": [
                    "type": "array",
                    "items": MCPToolDefinition.schema(
                        ["locale": MCPToolDefinition.string("e.g. de-DE"), "assetId": MCPToolDefinition.string("From testable.library.")],
                        required: ["locale", "assetId"]
                    ),
                    "description": "treatment library: one image per language.",
                ],
                "locales": ["type": "array", "items": ["type": "string"], "description": "The languages to test; default all."],
                "startsTest": ["type": "boolean", "description": "Start it once made, when Apple doesn't have to review it. Default false (a draft)."],
                "reason": MCPToolDefinition.why("Why this test, for the person."),
                "evidence": ["type": "array", "items": evidenceSchema, "description": "What it's based on."],
                "testId": MCPToolDefinition.string("deleteDraft, useVersion, stop: the testId from get_page_tests."),
                "versionId": MCPToolDefinition.string("useVersion: the versionId from get_page_tests' page.test.versions."),
                "proposalId": MCPToolDefinition.string("withdraw: your proposal's id."),
            ]),
            required: ["appId"]
        ),
        proposalKind: .artwork
    )

    private static let setSchema = MCPToolDefinition.schema(
        [
            "device": ["type": "string", "enum": ["iphone", "ipad"], "description": "iphone or ipad."],
            "locale": MCPToolDefinition.string("One of the page's languages, e.g. de-DE; leave it out for every language."),
            "fileIds": ["type": "array", "items": ["type": "string"], "description": "The fileIds the upload link returned, in order."],
        ],
        required: ["device", "fileIds"]
    )

    private static let versionSchema = MCPToolDefinition.schema(
        [
            "icon": MCPToolDefinition.string("An icon the build on the App Store has, from page.testIcons."),
            "screenshots": ["type": "array", "items": setSchema, "description": "Up to 10 files per device and language."],
            "appPreviews": ["type": "array", "items": setSchema, "description": "Up to 3 files per device and language."],
        ],
        required: []
    )

    private static let evidenceSchema = MCPToolDefinition.schema(
        ["kind": MCPToolDefinition.string("analytics, reviews, design, …"), "ref": MCPToolDefinition.string("What to look at.")],
        required: ["kind", "ref"]
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        var pageTests = try await MCPPageTests.load(app: arguments.string("appId"), in: context.workspace, provider: provider)
        switch try arguments.optionalString("action") ?? "create" {
        case "create":
            if let versions = try arguments.optionalArray("versions") {
                guard try arguments.optionalString("placement") == nil else {
                    throw MCPToolError.invalidArgument(name: "placement", expected: "nothing with versions: a test changes one or the other")
                }
                return try await createVersions(versions, arguments: arguments, pageTests: pageTests, context: context)
            }
            return try await create(arguments, pageTests: &pageTests, context: context)
        case let action where ["useVersion", "stop"].contains(action):
            return try await actOnRunning(action, arguments: arguments, pageTests: pageTests, context: context)
        case "deleteDraft": return try await deleteDraft(arguments, pageTests: pageTests, context: context)
        case "withdraw": return try await withdraw(arguments, pageTests: &pageTests, context: context)
        default: throw MCPToolError.invalidArgument(name: "action", expected: "create, deleteDraft, useVersion, stop or withdraw")
        }
    }

    private func create(_ arguments: MCPToolArguments, pageTests: inout MCPPageTests, context: MCPToolContext) async throws -> MCPToolOutcome {
        let input = try Self.input(arguments)
        let tests = try await pageTests.tests()
        var proposer = ProductPageTestProposer(
            extras: pageTests.extras, primaryLocale: pageTests.primary.code, tests: tests,
            queuedDeletions: ProductPageTestDeletion.queuedExperimentIDs(in: context.workspace.changes.changes(for: pageTests.app.id)),
            canAskForVariant: pageTests.canAskForVariant, client: context.clientName, now: now()
        )
        // Only a library treatment reads the library.
        if input.treatment == "library" {
            proposer.library = await pageTests.library().files
            proposer.refData = await pageTests.refData()
        }
        let target = "\(pageTests.target) · \(input.placement.title)"
        switch proposer.propose(input) {
        case let .refused(code, reason):
            return .refused(reason, target: target, details: ["code": .string(code)])
        case let .queued(proposal, asksForVariant, notes):
            if asksForVariant {
                let readiness = ProductPageTestReadiness(extras: pageTests.extras, placement: input.placement, primary: pageTests.primary.code)
                guard let kind = readiness.kind, pageTests.services.autopilot?.requestVariant(
                    appID: pageTests.app.id, role: input.placement == .header ? .header : .search, kind: kind
                ) == true else {
                    return .refused(String(localized: "The Autopilot run couldn’t be asked for a variant. Ask the person to open its run."), target: target)
                }
            }
            var replaced: ProductPageTestProposal.ID?
            try await pageTests.changeExtras(now: now()) { replaced = $0.receive(proposal) }
            var result: [String: JSONValue] = [
                "status": "queued",
                "proposalId": .string(proposal.id),
                "proposal": MCPPageTestsJSON.proposal(proposal),
                "next": .string(asksForVariant
                    ? String(localized: """
                    Atlas asked the Autopilot run for the variant: call next_step (it says design_variant) and send it with \
                    propose_artwork_variant. The test waits in Review & Push for the person, who creates it once the variant is in.
                    """)
                    : String(localized: "It waits in Review & Push: the person opens it, checks it and creates the test.")),
            ]
            if asksForVariant { result["variant"] = "asked" }
            if let replaced { result["replaced"] = .string(replaced) }
            if !notes.isEmpty { result["notes"] = .array(notes.map(JSONValue.string)) }
            return MCPToolOutcome(result: .object(result), isError: false, logLines: [.init(target: "\(target) · \(proposal.name)", outcome: .proposed)])
        }
    }

    /// The create arguments, checked for type; the proposer checks the rest.
    static func input(_ arguments: MCPToolArguments) throws -> ProductPageTestProposer.Input {
        guard let placementName = try arguments.optionalString("placement") else {
            throw MCPToolError.invalidArgument(name: "placement", expected: String(localized: "header or searchResults"))
        }
        let aliases: [String: ProductPageTestPlacement] = ["search": .searchResults, "searchresults": .searchResults, "header": .header]
        guard let placement = ProductPageTestPlacement(rawValue: placementName) ?? aliases[placementName.lowercased()] else {
            throw MCPToolError.invalidArgument(name: "placement", expected: String(localized: "header or searchResults (one per test)"))
        }
        var assets: [String: String] = [:]
        for item in try arguments.optionalArray("assets") ?? [] {
            guard let code = item["locale"]?.stringValue, let assetID = item["assetId"]?.stringValue else {
                throw MCPToolError.invalidArgument(name: "assets", expected: String(localized: "a list of {locale, assetId} objects"))
            }
            guard let locale = StoreLocaleCatalog.resolve(code).locale else {
                throw MCPToolError.notFound(String(localized: "“\(code)” isn’t an App Store locale. Use codes such as de-DE, ja or pt-BR."))
            }
            assets[locale.code] = assetID.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let locales = try arguments.optionalStrings("locales")?.map { code in
            guard let locale = StoreLocaleCatalog.resolve(code).locale else {
                throw MCPToolError.notFound(String(localized: "“\(code)” isn’t an App Store locale. Use codes such as de-DE, ja or pt-BR."))
            }
            return locale.code
        }
        return try ProductPageTestProposer.Input(
            name: arguments.optionalString("name"), placement: placement, trafficProportion: arguments.optionalInt("trafficProportion"),
            treatment: arguments.optionalString("treatment") ?? "variant", assets: assets, locales: locales,
            startsTest: arguments.optionalBool("startsTest") ?? false, reason: arguments.optionalString("reason") ?? "",
            evidence: evidence(arguments), layers: arguments.layers()
        )
    }

    /// `evidence` as lines: "analytics: search conversion 2.1%".
    static func evidence(_ arguments: MCPToolArguments) throws -> [String] {
        try (arguments.optionalArray("evidence") ?? []).map { entry in
            if let text = entry.stringValue { return text }
            guard let kind = entry["kind"]?.stringValue, let ref = entry["ref"]?.stringValue else {
                throw MCPToolError.invalidArgument(name: "evidence", expected: String(localized: "a list of {kind, ref} objects"))
            }
            return "\(kind): \(ref)"
        }
    }
}
