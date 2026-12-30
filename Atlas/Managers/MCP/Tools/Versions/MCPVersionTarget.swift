//
//  MCPVersionTarget.swift
//  Atlas
//

import Foundation

/// The version a tool reads or writes, from its `version` and `platform`:
/// the next version when they're left out, wherever it is by now. App Store
/// Connect's own when it has one, else the one started on this Mac or the
/// one Atlas would start (`StoreVersionContext`), read from the version on
/// the App Store and tied to its creation when written. Anything a tool
/// can't work on is refused with what to do.
struct MCPVersionTarget: Hashable {
    /// Which versions besides the next one a tool takes when they're named.
    enum Reach {
        /// Only a next version.
        case next
        /// The one on the App Store too: its Promotional Text can change.
        case live
        /// Every version App Store Connect lists, to read.
        case any
    }

    /// Where a next version App Store Connect doesn't have is.
    enum LocalState: String {
        case notStarted = "Not started"
        case started = "Started in Atlas"
        case queued = "Queued in Review & Push"
    }

    /// App Store Connect's version to read; nil keeps the one the app's
    /// pages open on.
    var versionID: StorePageVersion.ID?
    /// The next version, while App Store Connect doesn't have it: what's
    /// written waits with it.
    var local: QueuedAppVersion?
    var localState = LocalState.notStarted
    /// The version the app's pages show suggestions for. Another platform's
    /// has none there, so what's suggested for it is queued with it.
    var takesSuggestions = true
    /// The app has versions on several platforms.
    var showsPlatform = false

    @MainActor
    static func resolve(
        _ version: String?,
        platform: String? = nil,
        reach: Reach = .next,
        among listed: [StorePageVersion],
        app: StoreApp,
        in queue: ChangeQueue
    ) throws -> MCPVersionTarget {
        let versions = listed.filter { !$0.isQueued }
        let contexts = StoreVersionStore.contexts(for: app.id, versions: versions, queue: queue)
        guard !versions.isEmpty, let opening = contexts.first(where: { $0.platform == platform }) ?? contexts.first else { return MCPVersionTarget() }

        func next(of context: StoreVersionContext) -> MCPVersionTarget {
            var target = MCPVersionTarget(versionID: context.next.apple?.id ?? context.live?.id, local: context.next.local)
            if case .draft = context.next {
                let isQueued = queue.change(id: NewAppVersionChangeBuilder(appID: app.id).changeID(platform: context.platform)) != nil
                target.localState = isQueued ? .queued : .started
            }
            target.takesSuggestions = context.platform == contexts.first?.platform
            target.showsPlatform = contexts.count > 1
            return target
        }

        guard let version, version != opening.nextNumber else { return next(of: opening) }
        if platform == nil, let draft = contexts.first(where: { $0.next.local != nil && $0.isNextStarted && $0.nextNumber == version }) {
            return next(of: draft)
        }
        if reach != .next, let live = opening.live, live.versionString == version { return MCPVersionTarget(versionID: live.id) }
        let named = versions.filter { $0.versionString == version }
        if reach == .any, let older = named.first(where: { $0.platformOrIOS == opening.platform }) ?? (platform == nil ? named.first : nil) {
            return MCPVersionTarget(versionID: older.id)
        }
        throw MCPToolError.notFound(message(for: version, app: app.name, next: opening.nextNumber, inAppStoreConnect: !named.isEmpty))
    }

    /// Why `version` can't be read or written.
    static func message(for version: String, app: String, next: String, inAppStoreConnect: Bool) -> String {
        if inAppStoreConnect {
            return String(localized: "\(app)’s version being prepared is \(next), not \(version), which can’t change anymore. Texts are for \(next).")
        }
        return String(localized: """
        \(version) isn’t in App Store Connect or started in Atlas for \(app), whose next version is \(next). Leave the version out to write for \(next), \
        or propose \(version) with propose_app_version first.
        """, comment: "kind:error · an assistant named a version that isn't there")
    }

    /// The next version for a tool's result, while App Store Connect
    /// doesn't have it.
    var localJSON: JSONValue? {
        guard let local else { return nil }
        var json: [String: JSONValue] = [
            "versionString": .string(local.versionString),
            "state": .string(localState.rawValue),
            "editable": true,
            "queued": .bool(localState == .queued),
            "note": """
            Not in App Store Connect yet: its texts are the ones on the App Store until they're changed, and its whatsNew \
            starts empty. The first text queued for it (or accepted by the person) starts it, and "Create version" joins \
            Review & Push with it; when the person pushes, Atlas creates the version, then writes the texts into it.
            """,
        ]
        if showsPlatform, let name = MCPStorePlatform.name(of: local.platform) { json["platform"] = .string(name) }
        return .object(json)
    }
}
