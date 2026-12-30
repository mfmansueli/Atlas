//
//  GetOverviewTool+Version.swift
//  Atlas
//

import Foundation

/// The version `get_overview` is about: the next one while only Atlas has
/// it, like the Overview's card and the sidebar, else App Store Connect's.
extension GetOverviewTool {
    /// The next version written on this Mac, once the one before it is out
    /// for everyone.
    static func writtenDraft(after status: ReleaseStatus, app: StoreApp, in queue: ChangeQueue) -> StoreVersionDraft? {
        guard status.phase == .live, let state = ListingVersionState(listed: status.version.state) else { return nil }
        let platform = status.version.platform ?? StorePageVersion.iOSPlatform
        let live = StorePageVersion(
            id: status.version.id, listingVersion: ListingVersion(status.version.versionString, state: state), platform: platform
        )
        let versions = StoreVersionStore(queue: queue)
        versions.note(versions: [live], for: app.id)
        return versions.writtenDraft(for: app.id, platform: platform)
    }

    /// `storePage` when the version is only in Atlas.
    static func adding(_ draft: StoreVersionDraft, live: String, to storePage: JSONValue) -> JSONValue {
        guard case var .object(object) = storePage, object["error"] == nil else { return storePage }
        object["version"] = .string(draft.version.versionString)
        object["state"] = .string(onlyHereState)
        object["editable"] = true
        object["onTheAppStore"] = .string(live)
        return .object(object)
    }

    static let onlyHereState = "NOT_IN_APP_STORE_CONNECT"

    /// `forAPlan.submission` for it: nothing can be submitted before the
    /// person pushes it.
    static func submission(of draft: StoreVersionDraft) -> JSONValue {
        let version = draft.version.versionString
        return [
            "version": .string(version),
            "blockers": [.string("\(version) is only in Atlas: the person pushes it from Review & Push first, then a build is uploaded.")],
            "canSubmit": false,
        ]
    }
}
