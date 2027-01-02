//
//  ScreenshotPushController+Restore.swift
//  Atlas
//

import Foundation

extension ScreenshotPushController {
    /// The backup a screenshot push kept, if this Mac still has it.
    func backup(for record: PushRecord) -> ScreenshotBackup? {
        guard let id = record.screenshots?.backupID, let pushing = workspace?.pushing else { return nil }
        return pushing.backups.backup(id: id, appID: record.appID)
    }

    /// What putting back `record`'s screenshots does now: what comes back and
    /// what comes off, in every language. Nil without a backup.
    func restoreDraft(for record: PushRecord) async -> ScreenshotRestoreDraft? {
        await loadAppsIfNeeded()
        guard let workspace, let pushing = workspace.pushing, let backup = backup(for: record), let app = apps[record.appID] else { return nil }
        // What waits in Review & Push, and what's live.
        await loadPlan(for: app)
        let locales = record.screenshots?.locales ?? []
        let kept = Set(backup.images.map(\.locale))
        let codes = locales + kept.subtracting(locales).sorted()
        do {
            let context = try await context(for: app, pushing: pushing)
            let live = try await live(for: app, context: context, screenshots: workspace.screenshots)
            let document = try await workspace.screenshots.document(for: app, primaryLocale: context.primaryLocale)
            let input = ScreenshotPlanInput(
                appID: app.id, appName: app.name, document: document.followingCopies(in: live), live: live, context: context,
                fonts: workspace.screenshots.fonts
            )
            let drafter = ScreenshotRestoreDrafter(backup: backup, localeCodes: codes, input: input, plan: plans[app.id])
            let draft = await Task.detached(priority: .userInitiated) { drafter.draft() }.value
            loadRestoreThumbnails(draft, app: app)
            return draft
        } catch {
            let problem = AppleErrorCopy(
                String(localized: "What’s on the App Store page didn’t load.", comment: "kind:error · Restore previous screenshots"), error: error
            )
            loadBackupThumbnails(backup.images, appID: app.id)
            return .keptOnly(backup, codes: codes, primaryLocaleName: primaryLocaleName(for: app.id), problem: problem.text)
        }
    }

    /// Queues `requests` for review. Languages whose screenshots come from
    /// the template are pinned, so they're left out of re-rendering until Use
    /// Template Again and the next push doesn't replace them again. Changes
    /// made by hand in the same sets and not pushed are dropped. Returns
    /// whether it queued.
    @discardableResult
    func queueRestore(_ requests: [ScreenshotRestoreRequest], appID: StoreApp.ID) async -> Bool {
        guard let workspace, let pushing = workspace.pushing, !requests.isEmpty else { return false }
        await loadAppsIfNeeded()
        guard let app = apps[appID], let primary = contexts[appID]?.primaryLocale ?? StoreLocaleCatalog.locale(code: "en-US") else { return false }
        do {
            var document = try await workspace.screenshots.document(for: app, primaryLocale: primary)
            for request in requests {
                if request.pinsLocale != false { document.scope.pin(request.locale, at: now()) }
                guard let live = liveSets[appID] else { continue }
                for display in request.displays { document.dropHandEdits(locale: request.locale, displayType: display, live: live) }
            }
            try await workspace.screenshots.saveDocument(document, for: app)
        } catch {
            notice = String(localized: "Couldn’t queue the restore: \(error.localizedDescription)")
            return false
        }
        var state = pushing.state.state(appID: appID)
        for request in requests { state.queue(request) }
        try? pushing.state.save(state, appID: appID)
        bumpRevision(for: appID)
        await loadPlan(for: app)
        return true
    }

    /// Hands the toast to the app's Screenshots page, once.
    func consumeRestored(for appID: StoreApp.ID) -> ScreenshotRestoredMessage? {
        guard let message = restored, message.appID == appID else { return nil }
        restored = nil
        return message
    }
}
