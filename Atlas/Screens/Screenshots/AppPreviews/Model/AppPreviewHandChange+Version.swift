//
//  AppPreviewHandChange+Version.swift
//  Atlas
//

import Foundation

// Which version App Previews changed by hand go in: the one open, or the
// next one while App Store Connect doesn't have it. Then the change waits
// with "Create version 1.4", like a text written for it.
@MainActor
extension AppPreviewHandChange {
    /// The set as it ends after the push: the one waiting in Review & Push,
    /// else what the version open has. Nil when the version lacks the
    /// language.
    static func set(
        locale: String, displayType: ScreenshotDisplayType, live: LiveAppPreviewSet?, context: ScreenshotsContext,
        appID: StoreApp.ID, queue: ChangeQueue
    ) -> AppPreviewSetPush.Content? {
        if let change = queued(in: queue, appID: appID, locale: locale, displayType: displayType), let content = content(of: change) {
            // App Store Connect has the version now, with its own copies.
            return live.flatMap { content.carried(onto: $0.originals) } ?? content
        }
        guard let localization = context.localizations.first(where: { $0.key.code == locale }) else { return nil }
        let version = nextVersion(in: context, appID: appID, queue: queue)
        var content = AppPreviewSetPush.Content.start(
            appID: appID, localizationID: version?.localizationToken(localization.key) ?? localization.value,
            locale: locale, displayType: displayType, live: live
        )
        if version != nil { content.isFromVersionBefore = true }
        return content
    }

    /// Queues `change`. One for the next version starts it when nothing has
    /// yet; one for a version that takes no App Previews now says why.
    static func queue(_ change: PendingChange, context: ScreenshotsContext, in queue: ChangeQueue) {
        var change = change
        change.blockedReason = context.versionBlock
        queue.upsert(
            contentsOf: [change], waitingFor: nextVersion(in: context, appID: change.appID, queue: queue),
            showsPlatform: context.hasSeveralPlatforms
        )
    }

    /// The version they go in while App Store Connect doesn't have it.
    private static func nextVersion(in context: ScreenshotsContext, appID: StoreApp.ID, queue: ChangeQueue) -> QueuedAppVersion? {
        context.nextVersion(draft: queue.draft(for: appID, platform: context.platform)?.queuedVersion)
            .map { QueuedAppVersion(appID: appID, version: $0) }
    }
}
