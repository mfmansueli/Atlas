//
//  StoreVersionLockRules.swift
//  Atlas
//

import Foundation

/// Which queued changes can't go out while Apple has the version they were
/// written for, like after the person submitted it with some still in Review
/// & Push. Each says so on its row and a push skips it, until the version
/// can change again. Changes that wait for a version Atlas creates are
/// `StoreVersionDraftRules`' matter. As values.
struct StoreVersionLockRules {
    let appID: StoreApp.ID
    /// The app's versions, one context per platform.
    let contexts: [StoreVersionContext]
    /// Every version App Store Connect listed.
    let versions: [StorePageVersion]

    /// `change` with the reason it waits, or without one that's over.
    func settled(_ change: PendingChange) -> PendingChange {
        guard change.appID == appID, change.dependsOn == nil else { return change }
        // Its own problem, like a text over the limit, comes first.
        if let blocked = change.blockedReason, !ownReasons.contains(blocked) { return change }
        var settled = change
        settled.blockedReason = reason(for: change)
        return settled
    }

    /// Why `change` waits; nil when Apple takes it now, or it isn't about
    /// the next version. The App Store version's Promotional Text,
    /// Copyright and App Review details change at any time.
    private func reason(for change: PendingChange) -> String? {
        if AppPreviewHandChange.isChange(change) { return appPreviewsReason }
        if change.id.hasPrefix("storePage.\(appID).appInfo.") { return appInfoReason }
        if change.id.hasPrefix("storePage.\(appID).version.") {
            return locked.first { change.id.hasPrefix("storePage.\(appID).version.\($0.id).") }.map(Self.reason)
        }
        let information = AppInformationChangeBuilder.idPrefix(appID: appID)
        guard change.id.hasPrefix(information) else { return nil }
        let key = change.id.dropFirst(information.count)
        if ["choices", "tvPolicy"].contains(where: { key.hasPrefix("\(AppInformationPage.appPrivacy.rawValue).\($0).") }) { return appInfoReason }
        let general = "\(AppInformationPage.general.rawValue)."
        if Self.appInfoKeys.contains(where: { key == general + $0 }) { return appInfoReason }
        if key == general + AppInformationChangeBuilder.GeneralKey.contentRights { return locked.first.map(Self.reason) }
        return locked.first { key == general + "\($0.id).\(AppInformationChangeBuilder.GeneralKey.release)" }.map(Self.reason)
    }

    /// App Information's General fields that are the app info's.
    private static let appInfoKeys = [
        AppInformationChangeBuilder.GeneralKey.primaryCategory, AppInformationChangeBuilder.GeneralKey.secondaryCategory,
        AppInformationChangeBuilder.GeneralKey.gamesSubcategories, AppInformationChangeBuilder.GeneralKey.secondaryGamesSubcategories,
    ]

    /// The next versions Apple has now.
    private var locked: [StorePageVersion] { contexts.filter(\.stage.isWithApple).compactMap(\.next.apple) }

    /// Name, subtitle, privacy URLs and categories go with the app info,
    /// which the platforms share.
    private var appInfoReason: String? {
        contexts.first { $0.next.apple != nil && !$0.canEditAppInfo }?.next.apple.map(Self.reason)
    }

    /// iPhone's and iPad's App Previews go on the iOS version.
    private var appPreviewsReason: String? {
        let iOS = contexts.first { $0.platform == StorePageVersion.iOSPlatform }
        guard let next = iOS?.next.apple, !next.state.takesScreenshots else { return nil }
        return ScreenshotsContext.lockedReason(next)
    }

    private static func reason(_ version: StorePageVersion) -> String { StoreVersionDraftRules.lockedReason(version.versionString) }

    /// The reasons these rules give, for any of the app's versions.
    private var ownReasons: Set<String> {
        Set(versions.flatMap { version in
            let states: [ListingVersionState] = [version.state, .waitingForReview, .readyForReview]
            return [Self.reason(version)]
                + states.map { ScreenshotsContext.lockedReason(version.changing(state: $0, versionString: version.versionString)) }
        })
    }
}
