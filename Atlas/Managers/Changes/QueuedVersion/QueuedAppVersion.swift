//
//  QueuedAppVersion.swift
//  Atlas
//

import Foundation

/// The next App Store version before App Store Connect has it: one started
/// on this Mac (`StoreVersionDraft`), whether or not "Create version 1.2"
/// waits in Review & Push yet. Its texts start from the version before it,
/// can change, and are queued tied to it. Their requests name it, its
/// localizations and its App Review details with placeholders
/// (`QueuedVersionPlaceholder`) that the push fills in once it's created;
/// discarding it discards them.
struct QueuedAppVersion: Hashable, Sendable {
    var appID: StoreApp.ID
    var version: NewAppVersion
    /// The change that creates it, once it's queued.
    var changeID: PendingChange.ID
    /// Its Review & Push heading and row, which its texts join.
    var group: String
    var creationTitle: String

    var versionString: String { version.versionString }
    var platform: String { version.platform }

    /// The app's next versions App Store Connect doesn't have, one per
    /// platform: every draft on this Mac, with or without a change queued.
    @MainActor
    static func all(for appID: StoreApp.ID, in queue: ChangeQueue) -> [QueuedAppVersion] {
        queue.drafts(for: appID).filter { !$0.isCreated }.map(\.queuedVersion)
    }

    init(appID: StoreApp.ID, version: NewAppVersion) {
        self.appID = appID
        self.version = version
        changeID = NewAppVersionChangeBuilder(appID: appID).changeID(platform: version.platform)
        group = NewAppVersionChangeBuilder.group
        creationTitle = NewAppVersionChangeBuilder.title(for: version)
    }

    init?(change: PendingChange) {
        guard let version = NewAppVersionChangeBuilder.version(of: change) else { return nil }
        appID = change.appID
        self.version = version
        changeID = change.id
        group = change.group
        creationTitle = change.creation?.title ?? change.title
    }

    // MARK: - Placeholders

    /// Its `appStoreVersions` ID.
    var versionToken: String { QueuedVersionPlaceholder(kind: .version, platform: platform, versionString: versionString).token }

    /// Its localization of `locale`, which App Store Connect copies from the
    /// version before.
    func localizationToken(_ locale: StoreLocale) -> String {
        QueuedVersionPlaceholder(kind: .localization(locale.code), platform: platform, versionString: versionString).token
    }

    /// Its `appStoreReviewDetails`, made when it has none.
    var reviewDetailToken: String {
        QueuedVersionPlaceholder(kind: .reviewDetail, platform: platform, versionString: versionString).token
    }

    /// The app info App Store Connect makes with it: name, subtitle, privacy
    /// URLs and categories change there, not in the live one.
    var appInfoToken: String { QueuedVersionPlaceholder(kind: .appInfo, platform: platform, versionString: versionString).token }

    /// That app info's localization of `locale`.
    func appInfoLocalizationToken(_ locale: StoreLocale) -> String {
        QueuedVersionPlaceholder(kind: .appInfoLocalization(locale.code), platform: platform, versionString: versionString).token
    }

    /// That app info's age rating declaration.
    var ageRatingToken: String { QueuedVersionPlaceholder(kind: .ageRating, platform: platform, versionString: versionString).token }

    /// The version as the Store Page and App Information show it: editable,
    /// in Prepare for Submission, under its placeholder ID.
    var storePageVersion: StorePageVersion {
        StorePageVersion(
            id: versionToken,
            listingVersion: ListingVersion(versionString, state: .prepareForSubmission),
            platform: platform,
            createdDate: nil
        )
    }

    /// Builds and reads the Store Page changes written for it.
    var listingBuilder: ListingChangeBuilder {
        ListingChangeBuilder(
            appID: appID, ids: ListingResourceIDs(versionID: versionToken, appInfoID: appInfoToken), versionString: versionString
        )
    }

    // MARK: - Tying changes

    /// Whether `change` writes into this version.
    func isTied(_ change: PendingChange) -> Bool {
        change.appID == appID && change.dependsOn == changeID
    }

    /// `change` waiting with this version: one of its row's fields in
    /// Review & Push, pushed after it and discarded with it. There's nothing
    /// to restore: the version doesn't exist yet. Its conflict check stays,
    /// for a version App Store Connect turns out to have by the push. A
    /// change that doesn't write into it is returned as is.
    ///
    /// `always` ties one that names nothing of the version but that App
    /// Store Connect takes only with a new one: the app's content rights.
    func tie(_ change: PendingChange, always: Bool = false) -> PendingChange {
        guard always || mentions(change) else { return change }
        var tied = change
        // App Previews keep their own heading and page.
        guard change.section != .screenshots else {
            tied.dependsOn = changeID
            return tied
        }
        tied.section = .storePage
        tied.group = group
        tied.groupID = nil
        tied.dependsOn = changeID
        tied.restoreRequests = []
        tied.creation = PendingCreation(
            id: changeID,
            title: creationTitle,
            detail: String(localized: "New \(version.platformTitle) version in Prepare for Submission. The texts below go in once it’s created."),
            source: change.source,
            fields: [PendingChangePart(id: change.id, title: change.title, oldValue: change.oldValue, newValue: change.newValue, source: change.source)]
        )
        return tied
    }

    /// Whether a request of `change` (or its conflict check) names this
    /// version or something of it.
    func mentions(_ change: PendingChange) -> Bool {
        let named = change.requests.flatMap { QueuedVersionPlaceholder.all(in: $0) }
            + QueuedVersionPlaceholder.all(in: change.conflictCheck?.path ?? "")
        return named.contains { $0.platform == platform && $0.versionString == versionString }
    }
}
