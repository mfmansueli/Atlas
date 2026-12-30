//
//  QueuedAppVersion+Content.swift
//  Atlas
//

import Foundation

// The Store Page and App Information of a next version App Store Connect
// doesn't have: the version before it's, with its own placeholder IDs, so
// what's written for it is queued for it. App Store Connect copies the
// version before's texts into a new version, and makes a new app info with
// it (name, subtitle, privacy URLs, categories, age rating) unless one is
// being prepared already; App Review details it may not.
extension QueuedAppVersion {
    /// The version before's texts, which it follows until they're changed,
    /// with an empty What's New: that one is written for each version.
    func storePageContent(from base: StorePageContent) -> StorePageContent {
        var content = base
        content.version = storePageVersion
        content.versions = [storePageVersion] + base.versions.filter { $0.id != versionToken }
        content.texts = base.texts.mapValues { texts in texts.filter { $0.key != .whatsNew } }
        content.appInfoState = .prepareForSubmission
        content.ids.versionID = versionToken
        content.ids.versionLocalizations = Dictionary(
            uniqueKeysWithValues: base.ids.versionLocalizations.keys.map { ($0, localizationToken($0)) }
        )
        content.ids.appInfoID = appInfoToken
        content.ids.appInfoLocalizations = Dictionary(
            uniqueKeysWithValues: base.ids.appInfoLocalizations.keys.map { ($0, appInfoLocalizationToken($0)) }
        )
        return content
    }

    /// The version before's values. A build and its encryption answer are
    /// that version's own, so they aren't carried over.
    ///
    /// `keepsAgeRating` leaves the age rating declaration as App Store
    /// Connect's own instead of the one it will make with the version: the
    /// Age Rating page can save its answers right away, which needs a real
    /// ID.
    ///
    /// `keepsReview` leaves the App Review details with the version App
    /// Store Connect has: they can change at any time, so editing them
    /// doesn't start a next version that isn't started.
    func appInformationContent(from base: AppInformationContent, keepsAgeRating: Bool = false, keepsReview: Bool = false) -> AppInformationContent {
        var content = base
        content.version = storePageVersion
        content.versions = [storePageVersion] + base.versions.filter { $0.id != versionToken }
        content.appInfoState = .prepareForSubmission
        content.export.buildID = nil
        content.export.buildNumber = nil
        content.export.usesNonExemptEncryption = nil
        content.ids.versionID = versionToken
        if keepsReview, let version = base.version {
            content.ids.reviewVersion = version
        } else {
            content.ids.reviewDetailID = reviewDetailToken
        }
        content.ids.appInfoID = appInfoToken
        if keepsAgeRating {
            content.ids.ageRatingAppInfoID = base.ids.ageRatingAppInfoID ?? base.ids.appInfoID
        } else if base.ids.ageRatingDeclarationID != nil {
            content.ids.ageRatingDeclarationID = ageRatingToken
        }
        return content
    }

    /// App Privacy's URLs in the app info App Store Connect makes with the
    /// new version: the current one's values, with its placeholder IDs.
    func privacyURLsContent(from base: PrivacyURLsContent) -> PrivacyURLsContent {
        var content = base
        content.appInfoID = appInfoToken
        content.appInfoState = .prepareForSubmission
        content.locales = base.locales.map { remote in
            var remote = remote
            remote.localizationID = appInfoLocalizationToken(remote.locale)
            return remote
        }
        return content
    }

    /// The version a new one starts from: the newest on its platform, nil
    /// when it's the platform's first (then the one shown).
    func baseVersionID(among versions: [StorePageVersion]) -> StorePageVersion.ID? {
        StorePageVersion.pickerVersions(from: versions).first { $0.platformOrIOS == platform && !$0.isQueued }?.id
    }
}
