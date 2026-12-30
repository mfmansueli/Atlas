//
//  NewVersionPushFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// "Create version 2.0" for iOS with texts written for it, and what App
/// Store Connect answers.
enum NewVersionPushFixtures {
    static let version = NewAppVersion(versionString: "2.0", platform: "IOS")
    static let queued = QueuedAppVersion(appID: "app1", version: version)
    static let creation = NewAppVersionChangeBuilder(appID: "app1").change(for: version, showsPlatform: false)
    static let createPath = "/v1/appStoreVersions"
    static let created = [createPath: Data(#"{"data":{"type":"appStoreVersions","id":"ver9"}}"#.utf8)]
    static let lookup = AppStoreVersionLookup(appID: "app1", version: version)
    static let none = Data(#"{"data":[]}"#.utf8)
    static let english = Data(#"{"data":[{"id":"loc-en","attributes":{"locale":"en-US"}}]}"#.utf8)
    static let duplicate = AppStoreConnectError.rejected(
        statusCode: 409, code: "ENTITY_ERROR.ATTRIBUTE.INVALID.DUPLICATE", detail: "You've already used this version number."
    )
    /// "Version 2.0 wasn’t created…", on every row that waited for it.
    static let waits = PushItemStatus.notSent("Version 2.0 wasn’t created, so this wasn’t sent. It goes with the next push.")

    /// A list with one version, as the lookups read it.
    static func listed(_ number: String = "2.0", state: String = "PREPARE_FOR_SUBMISSION", id: String = "ver9") -> Data {
        Data(#"{"data":[{"id":"\#(id)","attributes":{"versionString":"\#(number)","platform":"IOS","appVersionState":"\#(state)"}}]}"#.utf8)
    }

    static func localizations(of versionID: String = "ver9") -> String {
        "/v1/appStoreVersions/\(versionID)/appStoreVersionLocalizations?fields%5BappStoreVersionLocalizations%5D=locale&limit=50"
    }

    static func text(_ field: String, path: String, type: String, value: String) -> PendingChange {
        let id = String(path.split(separator: "/").last ?? "")
        let body = #"{"data":{"type":"\#(type)","id":"\#(id)","attributes":{"\#(field)":"\#(value)"}}}"#
        return queued.tie(PendingChange(
            id: "text.\(field)", appID: "app1", section: .storePage, group: "Store Page · Version 2.0", title: field,
            oldValue: "", newValue: value, source: .assistant(client: "Claude Code"),
            requests: [PushRequest(method: .patch, path: path, body: Data(body.utf8))],
            conflictCheck: ConflictCheck(path: path, keyPath: ["data", "attributes", field], expected: nil)
        ))
    }

    static func localized(_ field: String, _ value: String) -> PendingChange {
        text(field, path: "/v1/appStoreVersionLocalizations/\(queued.localizationToken(.englishUS))", type: "appStoreVersionLocalizations", value: value)
    }

    static var whatsNew: PendingChange { localized("whatsNew", "Weekly reviews") }

    @MainActor
    static func controller(_ queue: ChangeQueue, _ transport: any PushTransport) -> PushController {
        let controller = PushController(queue: queue, history: PushHistory(), transport: transport)
        controller.queuedVersions.pacing = .immediate
        return controller
    }

    /// Pushes everything in `queue` to the end of the first round.
    @MainActor
    static func push(_ queue: ChangeQueue, via transport: any PushTransport) async -> PushController {
        let controller = controller(queue, transport)
        controller.push(queue.changes)
        await controller.waitUntilFinished()
        return controller
    }
}
