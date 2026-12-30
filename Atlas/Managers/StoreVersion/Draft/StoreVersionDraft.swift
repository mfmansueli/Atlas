//
//  StoreVersionDraft.swift
//  Atlas
//

import Foundation

/// The next version of an app on one platform, started on this Mac before
/// App Store Connect has it: its number, and who started it. Its texts are
/// the live version's, with an empty What's New, plus the changes queued
/// for it; only those are kept, so a text nobody changed follows the App
/// Store.
///
/// Starting one asks App Store Connect for nothing and puts nothing in
/// Review & Push. "Create version 1.4" joins the queue with the first
/// change written for it and leaves with the last one
/// (`StoreVersionDraftRules.settled`), unless someone asked for the version
/// itself (`isRequested`).
struct StoreVersionDraft: Hashable, Codable, Sendable {
    var appID: StoreApp.ID
    var version: NewAppVersion
    /// The person (New Version…) or an assistant (`propose_app_version`)
    /// asked for the version itself: it's created even with nothing written
    /// for it.
    var isRequested = false
    /// A push created it: App Store Connect has it, and what's still queued
    /// for it moves there once Atlas has read it.
    var isCreated = false
    /// New screenshots wait for it in Review & Push: it's created for them
    /// too (`ChangeQueue.imagesWait(for:)`).
    var hasImages = false
    var source: ChangeSource = .you
    /// Why this number, from an assistant.
    var reason: String?
    /// The app has versions on several platforms, so its row says which.
    var showsPlatform = false
    var startedAt: Date

    init(
        appID: StoreApp.ID, version: NewAppVersion, isRequested: Bool = false, source: ChangeSource = .you, reason: String? = nil,
        showsPlatform: Bool = false, startedAt: Date = .now
    ) {
        self.appID = appID
        self.version = version
        self.isRequested = isRequested
        self.source = source
        self.reason = reason
        self.showsPlatform = showsPlatform
        self.startedAt = startedAt
    }

    /// The draft behind a "Create version 1.4": one asked for by name, one
    /// queued by an Atlas from before drafts, or one that's there for its
    /// texts (`PendingCreation.isAutomatic`), put back after a discard.
    init?(requestedBy change: PendingChange) {
        guard NewAppVersionChangeBuilder(appID: change.appID).owns(change), let version = NewAppVersionChangeBuilder.version(of: change) else { return nil }
        let detail = change.creation?.detail ?? ""
        let standard = NewAppVersionChangeBuilder.detail(for: version)
        let reason = detail.hasPrefix(standard) ? detail.dropFirst(standard.count).trimmingCharacters(in: .whitespaces) : ""
        self.init(
            appID: change.appID, version: version, isRequested: change.creation?.isAutomatic != true, source: change.source,
            reason: reason.isEmpty ? nil : reason, showsPlatform: change.title.contains(version.platformTitle), startedAt: change.createdAt
        )
    }

    var platform: String { version.platform }

    /// The change that creates it, once it's queued.
    var changeID: PendingChange.ID { NewAppVersionChangeBuilder(appID: appID).changeID(platform: platform) }

    /// The version as its texts are written and queued.
    var queuedVersion: QueuedAppVersion { QueuedAppVersion(appID: appID, version: version) }

    /// "Create version 1.4". One nobody asked for by name is the person's:
    /// Reject All from an assistant takes its texts, not the version.
    var creationChange: PendingChange {
        var change = NewAppVersionChangeBuilder(appID: appID).change(
            for: version, showsPlatform: showsPlatform, source: isRequested ? source : .you, reason: reason, at: startedAt
        )
        if !isRequested { change.creation?.isAutomatic = true }
        return change
    }

    /// The same draft with nobody asking for the version itself: it's
    /// created only for what's written for it.
    var withoutRequest: StoreVersionDraft {
        var draft = self
        draft.isRequested = false
        draft.source = .you
        draft.reason = nil
        return draft
    }

    /// Whether this is the draft of `platform` for `appID`.
    func isFor(_ appID: StoreApp.ID, platform: String) -> Bool {
        self.appID == appID && self.platform == platform
    }
}
