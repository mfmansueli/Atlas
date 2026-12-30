//
//  PushController+VersionImages.swift
//  Atlas
//

import Foundation

// The version a push creates, for the screenshots that go with it: they're
// sent beside the changes (`ScreenshotPushController`), and wait here until
// the version is there or it's clear it won't be.
extension PushController {
    /// Screenshot pushes ask this push for the versions they need, and join
    /// the queue's "Create version 1.4".
    func waitForVersions() {
        screenshots.queue = queue
        screenshots.nextVersion = { [weak self] appID, version in
            guard let self else { throw CancellationError() }
            return try await versionForImages(version, appID: appID)
        }
        screenshots.nextPage = { [weak self] page in await self?.pageForImages(page) ?? false }
    }

    /// Creates the version of a `POST /v1/appStoreVersions`, or finds the
    /// one that's there; false for any other request.
    func sendNewVersion(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> Bool {
        guard let create = NewAppStoreVersionCreate(request) else { return false }
        let version = try await create.send(via: transport) { noteRequest($0) }
        if version.isNew { queuedVersions.noteNew(version.id) }
        update(index) { item in
            item.createdID = version.id
            item.createdIDs["appStoreVersions"] = version.id
        }
        screenshots.noteVersion(version.id, for: create.appID)
        return true
    }

    /// `version` once this push made it. Without its creation in the push,
    /// the one an earlier push made. Throws why it isn't there: its row says
    /// what went wrong, so the images only wait with it.
    func versionForImages(_ version: NewAppVersion, appID: StoreApp.ID) async throws -> MadeAppStoreVersion {
        let id = NewAppVersionChangeBuilder(appID: appID).changeID(platform: version.platform)
        while let item = items.first(where: { $0.id == id }) {
            if item.status == .done, let versionID = item.createdIDs["appStoreVersions"] {
                return MadeAppStoreVersion(id: versionID, versionString: version.versionString, isNew: queuedVersions.isNew(versionID))
            }
            guard phase == .running, !item.status.isFinished else {
                throw QueuedVersionPlaceholder.CreationFailed(versionString: version.versionString)
            }
            await queuedVersions.waitForProgress()
        }
        guard let transport else { throw AppStoreConnectError.invalidResponse }
        let found = try await AppStoreVersionLookup(appID: appID, version: version).find { path in
            let response = try await transport.fetch(path)
            noteRequest(response.rateLimit)
            return response.data
        }
        guard let found else { throw QueuedVersionPlaceholder.NotCreated(versionString: version.versionString) }
        return MadeAppStoreVersion(id: found.id, versionString: found.versionString, isNew: false)
    }

    /// Whether this push made the language page of the change `id`, once
    /// it's clear. Its images can't go without it: the page has texts, so
    /// they don't bring it along when it was left out.
    func pageForImages(_ id: PendingChange.ID) async -> Bool {
        while let item = items.first(where: { $0.id == id }) {
            guard item.status != .done else { return true }
            guard phase == .running, !item.status.isFinished else { return false }
            await queuedVersions.waitForProgress()
        }
        return false
    }
}
