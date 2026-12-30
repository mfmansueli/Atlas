//
//  ScreenshotPushController+NextVersion.swift
//  Atlas
//

import Foundation

// Images for the next version while App Store Connect doesn't have one:
// they're planned on the version on the App Store, "Create version 1.4"
// waits in Review & Push with them, and the push sends it first.
extension ScreenshotPushController {
    /// The version the images start: the one being written on this Mac,
    /// else the one after the version on the App Store.
    func nextVersion(for appID: StoreApp.ID, in context: ScreenshotsContext) -> NewAppVersion? {
        context.nextVersion(draft: queue?.draft(for: appID, platform: context.platform)?.queuedVersion)
    }

    /// The languages that version gets with it, whose page waits in Review &
    /// Push: their images go in the same push.
    func nextPages(for appID: StoreApp.ID, in context: ScreenshotsContext) -> [String: PendingChange.ID] {
        guard let version = nextVersion(for: appID, in: context) else { return [:] }
        return queue?.newPages(for: QueuedAppVersion(appID: appID, version: version)) ?? [:]
    }

    /// The creation joins the queue with the first image that needs it and
    /// leaves with the last one, like with a text.
    func keepNextVersionInStep(for appID: StoreApp.ID) {
        guard let queue, !queue.isPushing, !isRunning else { return }
        // A discarded image stays in the plan, for Undo, and needs no version.
        guard let plan = plans[appID], let version = plan.nextVersion, plan.groups.contains(where: \.waitsForVersion) else {
            queue.imagesLeft(for: appID)
            return
        }
        queue.imagesWait(for: QueuedAppVersion(appID: appID, version: version), showsPlatform: contexts[appID]?.hasSeveralPlatforms ?? false)
    }

    /// "Create version 1.4" was discarded: the images that need it stay out
    /// of review with it, until Undo.
    func discardImages(waitingFor changeIDs: Set<PendingChange.ID>) {
        for plan in plans.values {
            guard let version = plan.nextVersion,
                  changeIDs.contains(NewAppVersionChangeBuilder(appID: plan.appID).changeID(platform: version.platform))
            else { continue }
            discard(plan.groups.filter(\.waitsForVersion).flatMap(\.items))
        }
    }

    /// A push made `versionID`, or found it: the app's sets are read again
    /// from there.
    func noteVersion(_ versionID: String, for appID: StoreApp.ID) {
        madeVersionIDs[appID] = versionID
    }

    /// Whether `context` was read after the last push that made a version:
    /// not one that still has only the version on the App Store.
    func isCurrent(_ context: ScreenshotsContext, for appID: StoreApp.ID) -> Bool {
        guard let made = madeVersionIDs[appID], context.startsNextVersion else { return true }
        return context.version.id == made
    }

    /// What `versionID` has now: its localizations, and the sets App Store
    /// Connect copied into them.
    func versionSets(_ versionID: String, appID: StoreApp.ID) async throws -> ScreenshotSetMove.Target {
        guard let workspace, let pushing = workspace.pushing, let app = apps[appID] else { throw AppStoreConnectError.notFound(detail: nil) }
        let localizations = try await pushing.localizations(ofVersion: versionID)
        return try await ScreenshotSetMove.Target(
            localizations: localizations, live: workspace.screenshots.liveScreenshots(for: app, localizations: localizations)
        )
    }
}
