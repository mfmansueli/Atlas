//
//  ScreenshotPushRun+NextVersion.swift
//  Atlas
//

import Foundation

// Images for a version the same push creates: they wait for it (and for
// their language's page, when the old version doesn't have it), then its
// sets are read, since App Store Connect copies the old version's
// screenshots into it. Only a set that has exactly what was reviewed is
// touched; the version on the App Store never is.
extension ScreenshotPushRun {
    /// Finds the set in the version the push made. A set that goes in a
    /// version App Store Connect already had is left as it is.
    func moveToNextVersion(_ groupID: String) async throws {
        guard let group = sets[groupID]?.group, group.waitsForVersion,
              let version = plans.first(where: { $0.appID == group.appID })?.nextVersion
        else { return }
        let made = try await environment.nextVersion(group.appID, version)
        versionIDs[group.appID] = made.id
        if let page = group.waitsForPage, await !environment.nextPage(page) {
            throw QueuedVersionPlaceholder.PageNotMade(language: group.locale.name, versionString: made.versionString)
        }
        let read: @MainActor (Int) async throws -> ScreenshotPlanGroup? = { look in
            try await ScreenshotSetMove.moved(group, to: self.versionSets(group, versionID: made.id, look: look))
        }
        // One that was there has what it has: there's nothing to wait for,
        // unless this push made the page.
        let isFilling = made.isNew || group.waitsForPage != nil
        guard let moved = try await isFilling ? environment.versionPacing.first(read) : read(0) else {
            throw Self.failure(group, in: made)
        }
        sets[groupID] = ScreenshotSetProgress(group: moved)
        for item in moved.items {
            guard let index = items.firstIndex(where: { $0.id == item.id }) else { continue }
            items[index].plan = item
        }
    }

    /// Why the set planned isn't in the version.
    private static func failure(_ group: ScreenshotPlanGroup, in made: MadeAppStoreVersion) -> ScreenshotPushFailure {
        if group.waitsForPage != nil { return .stillAdding(language: group.locale.name, versionString: made.versionString) }
        return made.isNew ? .stillCopying(versionString: made.versionString) : .otherScreenshots(versionString: made.versionString)
    }

    /// The version's sets, read once per look however many sets wait. A new
    /// language's are read after its page was made, not with the others.
    private func versionSets(_ group: ScreenshotPlanGroup, versionID: String, look: Int) async throws -> ScreenshotSetMove.Target {
        let key = "\(versionID)|\(group.waitsForPage ?? "")|\(look)|\(round)"
        if let read = versionReads[key] { return try await read.value }
        let read = Task { try await environment.versionSets(group.appID, versionID) }
        versionReads[key] = read
        return try await read.value
    }

    /// The "Create version 1.4" changes this push's images go in, by id.
    var creationIDs: Set<PendingChange.ID> {
        Set(plans.compactMap { plan in
            guard let version = plan.nextVersion, plan.groups.contains(where: { $0.waitsForVersion && groupOrder.contains($0.id) }) else { return nil }
            return NewAppVersionChangeBuilder(appID: plan.appID).changeID(platform: version.platform)
        })
    }

    /// Whether the image waits for a version that wasn't there: Retry sends
    /// it again with the version.
    func waitsForVersion(_ item: ScreenshotUploadItem) -> Bool {
        guard case .notSent = item.status else { return false }
        return sets[item.groupID]?.group.waitsForVersion == true
    }

    /// Images left behind because their version wasn't created.
    var waitsForVersion: Bool { items.contains(where: waitsForVersion) }
}
