//
//  StoreVersionStore+HandOver.swift
//  Atlas
//

import Foundation

// Keeping what's written on this Mac with the right version: a draft App
// Store Connect has by now hands its changes over to that version, keeping
// their values and sources. Nothing moves while a push runs, which looks its
// changes up by id; the read after it moves them.
extension StoreVersionStore {
    /// App Store Connect's versions changed: a draft it has takes its number
    /// and is no longer created by the push, one it lost is created again,
    /// and one whose number is already out gets the next.
    func keepDraftsInStep(for appID: StoreApp.ID) {
        guard !queue.isPushing else { return }
        let versions = versions(for: appID)
        for draft in queue.drafts(for: appID) {
            let pair = StorePages.pair(on: draft.platform, in: versions)
            if let next = pair.next {
                queue.draftWasCreated(for: appID, platform: draft.platform, as: next.versionString, isLocked: !next.isEditable)
                continue
            }
            if draft.isCreated { queue.draftIsMissing(for: appID, platform: draft.platform) }
            if let latest = NewAppVersionRules.latest(on: draft.platform, in: versions),
               !NewAppVersion.isHigher(draft.version.versionString, than: latest.versionString)
            {
                queue.renumberDraft(for: appID, platform: draft.platform, to: NewAppVersion.next(after: latest.versionString))
            }
        }
        lockChanges(for: appID)
    }

    /// Changes queued for App Store Connect's own next version wait while
    /// Apple has it, and go out again once it can change
    /// (`StoreVersionLockRules`).
    private func lockChanges(for appID: StoreApp.ID) {
        let rules = StoreVersionLockRules(appID: appID, contexts: contexts(for: appID), versions: versions(for: appID))
        queue.updateDrafts { _, changes in changes = changes.map(rules.settled) }
    }

    /// The Store Page read App Store Connect's texts and IDs: what waited
    /// for the version goes to it, and texts queued for the version on the
    /// App Store, which takes only Promotional Text, go to the next one. App
    /// Information's changes wait until its own values are read: a push
    /// before that looks at them itself (`PushController.conflictCheck`).
    func handOver(to pages: StorePages, appID: StoreApp.ID) {
        guard !queue.isPushing else { return }
        if let next = pages.next, let draft = queue.draft(for: appID, platform: pages.platform) {
            let version = draft.queuedVersion
            queue.apply(.storePage(queue.changes(waitingFor: draft), writtenFor: version.listingBuilder, onto: next))
            queue.apply(.appPreviews(queue.changes(waitingFor: draft), writtenFor: version, onto: next.ids))
        }
        moveStrays(from: pages, appID: appID)
        moveStrayAppPreviews(from: pages, appID: appID)
        // What moved goes out only if the version takes it now.
        lockChanges(for: appID)
    }

    /// App Information read the version's own IDs and values: what waited
    /// for it goes onto them.
    func handOver(to content: AppInformationContent, appID: StoreApp.ID) {
        guard !queue.isPushing, let version = content.version, !version.isQueued, version.isEditable,
              let draft = queue.draft(for: appID, platform: version.platformOrIOS), draft.isCreated
        else { return }
        queue.apply(.appInformation(queue.changes(waitingFor: draft), writtenFor: draft.queuedVersion, onto: content))
    }

    /// Texts queued for the version on the App Store or its app info, from
    /// before it went out or from an older Atlas, which Apple would refuse.
    private func moveStrays(from pages: StorePages, appID: StoreApp.ID) {
        guard let live = pages.live else { return }
        let builder = ListingChangeBuilder(appID: appID, ids: live.ids, versionString: live.version.versionString)
        let strays = queue.changes(for: appID, section: .storePage).filter { change in
            switch builder.level(of: change) {
            case .version: builder.keys(of: change)?.fields != [.promotionalText]
            case .app: live.ids.appInfoID != pages.next?.ids.appInfoID
            case nil: false
            }
        }
        guard !strays.isEmpty else { return }
        if let next = pages.next {
            queue.apply(.storePage(strays, writtenFor: builder, onto: next))
        } else {
            startNextVersion(for: appID, platform: pages.platform)
            guard let version = queue.draft(for: appID, platform: pages.platform)?.queuedVersion else { return }
            queue.apply(.storePage(strays, writtenFor: builder, onto: version.storePageContent(from: live), tying: version))
        }
    }

    /// The same for App Previews changed by hand, which go on a version's
    /// localizations too.
    private func moveStrayAppPreviews(from pages: StorePages, appID: StoreApp.ID) {
        guard let live = pages.live else { return }
        let localizations = Set(live.ids.versionLocalizations.values)
        let strays = queue.changes(for: appID, section: .screenshots).filter { change in
            AppPreviewHandChange.content(of: change).map { localizations.contains($0.localizationID) } ?? false
        }
        guard !strays.isEmpty else { return }
        if let next = pages.next {
            queue.apply(.appPreviews(strays, writtenFor: live.ids, onto: next.ids))
        } else {
            startNextVersion(for: appID, platform: pages.platform)
            guard let version = queue.draft(for: appID, platform: pages.platform)?.queuedVersion else { return }
            queue.apply(.appPreviews(strays, writtenFor: live.ids, onto: version.storePageContent(from: live).ids, tying: version))
        }
    }
}
