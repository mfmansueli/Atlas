//
//  StorePageViewModel+NewVersion.swift
//  Atlas
//

import Foundation

// New Version…: a version asked for by name, with its platform and number.
// Unlike one that starts with the first change (`startNextVersion()`), it's
// queued right away as one change in Review & Push ("Create version 1.5")
// and stays there until it's pushed or discarded. After the push, the Store
// Page reloads on App Store Connect's own.
extension StorePageViewModel {
    private var newVersionBuilder: NewAppVersionChangeBuilder { NewAppVersionChangeBuilder(appID: app.id) }

    private var listedVersions: [StorePageVersion] { versions.versions(for: app.id) }

    private var contexts: [StoreVersionContext] { versions.contexts(for: app.id) }

    /// The app's platforms, iOS first: the sheet's choices.
    var newVersionPlatforms: [String] { contexts.map(\.platform) }

    /// New Version… is offered: a platform's next version isn't started,
    /// here or in App Store Connect.
    var canCreateVersion: Bool { contexts.contains { !$0.isNextStarted } }

    /// The sheet's starting point: the first platform free for one, and
    /// its latest number plus one.
    var newVersionStart: NewAppVersion {
        let context = contexts.first { !$0.isNextStarted } ?? contexts.first
        let platform = context?.platform ?? StorePageVersion.iOSPlatform
        return NewAppVersion(versionString: suggestedNewVersionNumber(on: platform), platform: platform)
    }

    /// Change Number's starting point: the next version as it's numbered now.
    var nextNumberStart: NewAppVersion {
        guard let context else { return newVersionStart }
        return NewAppVersion(versionString: context.nextNumber, platform: context.platform)
    }

    func suggestedNewVersionNumber(on platform: String) -> String {
        NewAppVersionRules.suggestedNumber(on: platform, in: listedVersions)
    }

    /// The latest version on `platform`, for the sheet's hint.
    func latestVersion(on platform: String) -> StorePageVersion? {
        NewAppVersionRules.latest(on: platform, in: listedVersions)
    }

    /// Why `version` can't be created, or nil.
    func newVersionProblem(_ version: NewAppVersion) -> NewAppVersionProblem? {
        NewAppVersionRules.problem(for: NewAppVersion(versionString: version.versionString, platform: version.platform), in: listedVersions)
    }

    /// The new versions waiting in Review & Push.
    var queuedNewVersions: [NewAppVersion] {
        newVersionBuilder.queued(in: queue).compactMap(NewAppVersionChangeBuilder.version(of:))
    }

    func openNewVersion() {
        sheet = .newVersion
    }

    /// Add to Review & Push: the version replaces one started for the same
    /// platform and takes over its texts. Returns false when App Store
    /// Connect wouldn't take it.
    @discardableResult
    func queueNewVersion(_ draft: NewAppVersion) -> Bool {
        let version = NewAppVersion(versionString: draft.versionString, platform: draft.platform)
        guard newVersionProblem(version) == nil else { return false }
        queue.upsert(newVersionBuilder.change(for: version, showsPlatform: newVersionPlatforms.count > 1))
        sheet = nil
        tab = .next
        toast = ToastMessage(text: String(localized: "Version \(version.versionString) waits in Review & Push. Its texts here go in with it.", comment: "kind:toast"))
        if version.platform == pages?.platform { rebuild() } else { Task { await selectPlatform(version.platform) } }
        return true
    }
}
