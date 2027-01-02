//
//  ProposePageTestTool+Versions.swift
//  Atlas
//

import Foundation

/// `propose_page_test` with `versions`, and its actions on a running test:
/// using a version and stopping. Each waits as a suggestion on the page
/// test's page in Screenshots, where the person goes on with it and
/// confirms; nothing reaches App Store Connect before.
extension ProposePageTestTool {
    /// The page as Apple has it, for the tool's page actions.
    private func page(of pageTests: MCPPageTests, in workspace: MCPWorkspace) async throws -> (services: any PageTestServices, snapshot: PageTestSnapshot) {
        guard let services = pageProvider(workspace) else { throw MCPToolError.unavailable(MCPPageTests.unavailable) }
        do {
            return try await (services, services.snapshot(for: pageTests.app))
        } catch {
            throw MCPToolError.unavailable(String(
                localized: "App Store Connect didn’t give \(pageTests.app.name)’s page: \(ProductPageTestRun.text(for: error))", comment: "kind:error"
            ))
        }
    }

    /// What's wrong with the words, for every action.
    private static func textRefusal(_ arguments: MCPToolArguments) throws -> (code: String, reason: String)? {
        let reason = try arguments.optionalString("reason")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if reason.isEmpty { return ("no_reason", String(localized: "Send reason: why, in a sentence the person reads.", comment: "kind:error")) }
        if let refusal = AssistantTextLimits.whyRefusal(reason, field: "reason") { return ("too_long", refusal) }
        let name = try arguments.optionalString("name") ?? ""
        guard name.count > ProductPageTestProposal.maxName else { return nil }
        return ("too_long", String(
            localized: "name is \(name.count) characters; keep it to \(ProductPageTestProposal.maxName).", comment: "kind:error"
        ))
    }

    // MARK: - A test with versions

    func createVersions(
        _ items: [JSONValue], arguments: MCPToolArguments, pageTests: MCPPageTests, context: MCPToolContext
    ) async throws -> MCPToolOutcome {
        let target = pageTests.target
        guard context.allows(.screenshots) else { return .refused(MCPProposalKind.screenshots.refusal, target: target) }
        if let refusal = try Self.textRefusal(arguments) { return .refused(refusal.reason, target: target, details: ["code": .string(refusal.code)]) }
        let traffic = try arguments.optionalInt("trafficProportion") ?? PageTestDraft.defaultTraffic
        guard ProductPageTestProposal.trafficRange.contains(traffic) else {
            return .refused(
                String(localized: "trafficProportion is the percent of people who see a version, from 1 to 100.", comment: "kind:error"),
                target: target, details: ["code": "bad_traffic"]
            )
        }
        let devices = await MCPScreenshotDevices.load(for: pageTests.app, document: pageTests.document, in: context.workspace)
        guard devices.family.hasIPhoneAndIPad else {
            return .refused(
                String(localized: "Apple’s page tests are only for apps on iPhone and iPad.", comment: "kind:error"),
                target: target, details: ["code": "not_on_iphone"]
            )
        }
        let (services, snapshot) = try await page(of: pageTests, in: context.workspace)
        guard snapshot.liveVersion != nil else {
            return .refused(
                String(localized: "\(pageTests.app.name) isn’t on the App Store yet: there’s no page to test against.", comment: "kind:error"),
                target: target, details: ["code": "no_live_page"]
            )
        }
        if let test = snapshot.test, !test.experiment.isFinished {
            return .refused(
                String(
                    localized: "“\(test.name)” is \(test.experiment.stateTitle), and App Store Connect runs one test at a time. Propose this once it’s over.",
                    comment: "kind:error"
                ),
                target: target, details: ["code": "test_in_progress", "testId": .string(test.experiment.id)]
            )
        }
        var versions = MCPPageTestVersions(
            app: pageTests.app, snapshot: snapshot, workspace: context.workspace, folder: services.files, client: context.clientName
        )
        versions.images = images
        versions.videos = videos
        try versions.read(items)
        guard versions.problems.isEmpty else {
            return .refused(versions.problems.joined(separator: " "), target: target, details: ["code": "bad_versions"])
        }
        let draft: PageTestDraft
        do {
            draft = try PageTestDraft(name: arguments.optionalString("name") ?? "", trafficProportion: traffic, versions: versions.save())
        } catch {
            throw MCPToolError.unavailable(String(localized: "The files couldn’t be copied: \(error.localizedDescription)", comment: "kind:error"))
        }
        return try suggest(.prepare(draft), arguments: arguments, pageTests: pageTests, context: context, notes: versions.notes)
    }

    // MARK: - A running test

    func actOnRunning(_ action: String, arguments: MCPToolArguments, pageTests: MCPPageTests, context: MCPToolContext) async throws -> MCPToolOutcome {
        let target = pageTests.target
        if let refusal = try Self.textRefusal(arguments) { return .refused(refusal.reason, target: target, details: ["code": .string(refusal.code)]) }
        let testID = try arguments.string("testId").trimmingCharacters(in: .whitespacesAndNewlines)
        let (_, snapshot) = try await page(of: pageTests, in: context.workspace)
        guard let test = snapshot.test, test.experiment.id == testID else {
            return .refused(
                String(localized: "\(pageTests.app.name) has no test “\(testID)” now. Use get_page_tests.", comment: "kind:error"),
                target: target, details: ["code": "unknown_test"]
            )
        }
        guard test.isRunning else {
            return .refused(
                String(localized: "“\(test.name)” is \(test.experiment.stateTitle), not running.", comment: "kind:error"),
                target: target, details: ["code": "not_running"]
            )
        }
        if action == "stop" { return try suggest(.stop(testID: testID), arguments: arguments, pageTests: pageTests, context: context) }
        let versionID = try arguments.string("versionId").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let version = test.version(id: versionID) else {
            return .refused(
                String(localized: "“\(test.name)” has no version “\(versionID)”. get_page_tests lists them in page.test.versions.", comment: "kind:error"),
                target: target, details: ["code": "unknown_version"]
            )
        }
        return try suggest(
            .use(testID: testID, versionID: versionID, title: test.title(of: version)), arguments: arguments, pageTests: pageTests, context: context
        )
    }

    // MARK: - Waiting for the person

    private func suggest(
        _ action: PageTestSuggestion.Action, arguments: MCPToolArguments, pageTests: MCPPageTests, context: MCPToolContext, notes: [String] = []
    ) throws -> MCPToolOutcome {
        let suggestion = try PageTestSuggestion(
            id: "pts-" + UUID().uuidString.lowercased().prefix(8), action: action, client: context.clientName,
            why: arguments.string("reason").trimmingCharacters(in: .whitespacesAndNewlines), layers: arguments.layers(), receivedAt: now()
        )
        let replaced = suggestions.suggestion(for: pageTests.app.id)
        suggestions.put(suggestion, for: pageTests.app.id)
        let next = switch action {
        case .prepare: String(
                localized: "It waits in Screenshots → Page Test: the person adds the versions, checks them and submits the test.",
                comment: "kind:other"
            )
        case let .use(_, _, title): String(
                localized: "It waits in Screenshots → Page Test: the person uses \(title) from there and confirms it. It can’t be undone.",
                comment: "kind:other"
            )
        case .stop: String(
                localized: "It waits in Screenshots → Page Test: the person stops the test from there and confirms it.",
                comment: "kind:other"
            )
        }
        var result: [String: JSONValue] = [
            "status": "queued", "proposalId": .string(suggestion.id), "suggestion": MCPPageTestsJSON.suggestion(suggestion), "next": .string(next),
        ]
        if let replaced { result["replaced"] = .string(replaced.id) }
        if !notes.isEmpty { result["notes"] = .array(notes.map(JSONValue.string)) }
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [.init(target: pageTests.target, outcome: .proposed)])
    }

    /// Takes back the caller's own; nil when `id` isn't one of these.
    func withdrawSuggestion(_ id: String, pageTests: MCPPageTests, context: MCPToolContext) -> MCPToolOutcome? {
        guard let suggestion = suggestions.suggestion(for: pageTests.app.id), suggestion.id == id else { return nil }
        guard suggestion.client == context.clientName else {
            return .refused(
                String(localized: "Suggested by \(suggestion.client), not by you: left for the person."), target: pageTests.target,
                details: ["code": "not_yours"]
            )
        }
        suggestions.remove(for: pageTests.app.id)
        return MCPToolOutcome(
            result: ["status": "withdrawn", "proposalId": .string(id)], isError: false, logLines: [.init(target: pageTests.target, outcome: .proposed)]
        )
    }
}
