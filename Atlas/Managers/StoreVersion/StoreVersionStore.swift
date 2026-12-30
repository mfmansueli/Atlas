//
//  StoreVersionStore.swift
//  Atlas
//

import Foundation
import Observation

/// Every app's versions, once for all pages: the version on the App Store,
/// the next one and where it is, per platform (`StoreVersionContext`).
/// Whatever reads versions from App Store Connect (the Store Page, App
/// Information, the release card, the overview's summaries) says here what
/// it read, so after any read every page shows the same version and state.
/// Shared through the SwiftUI environment, like `ChangeQueue`.
///
/// It also keeps the next version started on this Mac in step with App
/// Store Connect: once a version shows up there, what was written here
/// moves to it (`StoreVersionStore+HandOver.swift`).
@MainActor
@Observable
final class StoreVersionStore {
    /// What App Store Connect said last about one app.
    private struct Reading: Hashable {
        var versions: [StorePageVersion]
        /// The state of the app info being prepared with the next version;
        /// nil when the last read didn't say.
        var appInfoState: AppInfoState?
    }

    private var readings: [StoreApp.ID: Reading] = [:]
    let queue: ChangeQueue

    init(queue: ChangeQueue) {
        self.queue = queue
    }

    // MARK: - Reading

    /// One per platform, iOS first; none before the app's versions were
    /// read.
    func contexts(for appID: StoreApp.ID) -> [StoreVersionContext] {
        guard let reading = readings[appID] else { return [] }
        return Self.contexts(for: appID, versions: reading.versions, appInfoState: reading.appInfoState, queue: queue)
    }

    /// The same from `versions` just read, for what answers an assistant.
    static func contexts(
        for appID: StoreApp.ID, versions: [StorePageVersion], appInfoState: AppInfoState? = nil, queue: ChangeQueue
    ) -> [StoreVersionContext] {
        let platforms = NewAppVersionRules.platforms(in: versions)
        return (platforms.isEmpty ? [StorePageVersion.iOSPlatform] : platforms).map { platform in
            StoreVersionContext(
                appID: appID, platform: platform, versions: versions,
                draft: queue.draft(for: appID, platform: platform)?.queuedVersion, appInfoState: appInfoState
            )
        }
    }

    /// The context of `platform`, or of the one the app's pages open on: iOS
    /// when the app has it. Nil before the versions were read.
    func context(for appID: StoreApp.ID, platform: String? = nil) -> StoreVersionContext? {
        let contexts = contexts(for: appID)
        guard let platform else { return contexts.first }
        return contexts.first { $0.platform == platform }
    }

    /// Every version App Store Connect listed, all platforms.
    func versions(for appID: StoreApp.ID) -> [StorePageVersion] {
        readings[appID]?.versions ?? []
    }

    /// Whether `suggestion` waits for the next version to be editable again:
    /// a text or a General page value, while Apple has the version. It's out
    /// of the badges, the Overview and Accept All until then.
    func waits(_ suggestion: FieldSuggestion) -> Bool {
        let isVersions = switch suggestion.target.scope {
        case .storePage: true
        case let .appInformation(page): page == AppInformationPage.general.rawValue
        case .accessibility, .appPrivacy: false
        }
        return isVersions && suggestionsWait(for: suggestion.appID)
    }

    /// The same for everything that goes into the version, like screenshot
    /// captions.
    func suggestionsWait(for appID: StoreApp.ID) -> Bool {
        context(for: appID)?.suggestionsWait ?? false
    }

    /// The next version while only Atlas has it and something waits for it:
    /// a text, an image, or the version itself when someone asked for it.
    func writtenDraft(for appID: StoreApp.ID, platform: String? = nil) -> StoreVersionDraft? {
        guard let context = context(for: appID, platform: platform), case .draft = context.next,
              let draft = queue.draft(for: appID, platform: context.platform),
              draft.isRequested || draft.hasImages || !queue.changes(waitingFor: draft).isEmpty else { return nil }
        return draft
    }

    // MARK: - What was read

    /// Both versions with their texts, from the Store Page.
    func note(_ pages: StorePages, for appID: StoreApp.ID) {
        note(versions: pages.versions, appInfoState: pages.next?.appInfoState, for: appID)
        handOver(to: pages, appID: appID)
    }

    /// One version's texts.
    func note(_ content: StorePageContent, for appID: StoreApp.ID) {
        note(versions: content.versions, appInfoState: content.version.state.isLive ? nil : content.appInfoState, for: appID)
    }

    /// App Information, with the app info being prepared when there's one.
    func note(_ content: AppInformationContent, for appID: StoreApp.ID) {
        note(versions: content.versions, appInfoState: content.appInfoState.flatMap { $0.isFinished ? nil : $0 }, for: appID)
        handOver(to: content, appID: appID)
    }

    /// The app's versions, and the state of the app info being prepared when
    /// that was read too.
    func note(versions: [StorePageVersion], appInfoState: AppInfoState? = nil, for appID: StoreApp.ID) {
        let versions = versions.filter { !$0.isQueued }
        guard !versions.isEmpty else { return }
        var reading = Reading(versions: versions, appInfoState: appInfoState)
        // The app info moves along with its version, so what was known of it
        // holds only while the versions are as they were.
        if appInfoState == nil, let known = readings[appID], known.versions == versions { reading.appInfoState = known.appInfoState }
        if readings[appID] != reading { readings[appID] = reading }
        keepDraftsInStep(for: appID)
    }

    /// The version the release card follows: the one on its way, else the
    /// one on the App Store, which means none is on its way.
    func note(_ release: ReleaseVersion, for appID: StoreApp.ID) {
        guard let known = readings[appID], let state = ListingVersionState(listed: release.state) else { return }
        let platform = release.platform ?? StorePageVersion.iOSPlatform
        var versions = known.versions
        if let index = versions.firstIndex(where: { $0.id == release.id }) {
            versions[index] = versions[index].changing(state: state, versionString: release.versionString)
        } else {
            let isFirst = !versions.contains { $0.platformOrIOS == platform }
            versions.insert(
                StorePageVersion(
                    id: release.id, listingVersion: ListingVersion(release.versionString, state: state, isFirstVersion: isFirst),
                    platform: release.platform, createdDate: nil
                ),
                at: 0
            )
        }
        if state.isLive {
            versions.removeAll { $0.platformOrIOS == platform && $0.id != release.id && $0.state != .unknown }
        }
        guard versions != known.versions else { return }
        note(versions: versions, for: appID)
    }

    // MARK: - The next version

    /// Starts writing the next version, with the number after the latest.
    /// Nothing is asked of App Store Connect and nothing is queued. Does
    /// nothing when there's one already.
    func startNextVersion(for appID: StoreApp.ID, platform: String? = nil, source: ChangeSource = .you) {
        guard let context = context(for: appID, platform: platform), case let .suggested(version) = context.next else { return }
        queue.startDraft(StoreVersionDraft(
            appID: appID, version: version.version, source: source, showsPlatform: contexts(for: appID).count > 1
        ))
    }

    /// Gives the next version another number while App Store Connect doesn't
    /// have it, starting it if nothing was written yet. What's written stays.
    /// Returns why App Store Connect wouldn't take the number, or nil when
    /// it's changed.
    func changeNextNumber(for appID: StoreApp.ID, platform: String? = nil, to versionString: String) -> NewAppVersionProblem? {
        guard let context = context(for: appID, platform: platform) else { return nil }
        let version = NewAppVersion(versionString: versionString, platform: context.platform)
        if let problem = NewAppVersionRules.problem(for: version, in: versions(for: appID)) { return problem }
        startNextVersion(for: appID, platform: context.platform)
        queue.renumberDraft(for: appID, platform: context.platform, to: version.versionString)
        return nil
    }

    /// Gives the next version up, with everything written for it.
    func discardNextVersion(for appID: StoreApp.ID, platform: String? = nil) {
        guard let context = context(for: appID, platform: platform) else { return }
        queue.discardDraft(for: appID, platform: context.platform)
    }
}
