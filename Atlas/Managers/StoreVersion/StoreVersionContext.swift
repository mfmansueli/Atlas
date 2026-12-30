//
//  StoreVersionContext.swift
//  Atlas
//

import Foundation

/// Which versions an app has on one platform, and what follows from that:
/// the version on the App Store, the next one, where the next one is, the
/// tab the Store Page opens on, and what can change now. Every page reads
/// these from here (`StoreVersionStore`), so none works out a number or a
/// state by itself. Values only: nothing is read or written.
struct StoreVersionContext: Hashable, Sendable {
    let appID: StoreApp.ID
    /// App Store Connect's platform, e.g. `IOS`.
    let platform: String
    /// The version people see; nil before the first one is out.
    var live: StorePageVersion?
    var next: StoreNextVersion
    /// The state of the app info that goes with App Store Connect's next
    /// version; nil when it wasn't read, or before there's such a version.
    var appInfoState: AppInfoState?

    /// From the versions App Store Connect has, and the draft kept on this
    /// Mac. App Store Connect's own next version always wins over a draft.
    init(
        appID: StoreApp.ID, platform: String, versions: [StorePageVersion], draft: QueuedAppVersion? = nil, appInfoState: AppInfoState? = nil
    ) {
        self.appID = appID
        self.platform = platform
        let pair = StorePages.pair(on: platform, in: versions)
        live = pair.live
        if let version = pair.next {
            next = .apple(version)
            self.appInfoState = appInfoState
        } else if let draft {
            next = .draft(draft)
        } else {
            let number = NewAppVersionRules.suggestedNumber(on: platform, in: versions)
            next = .suggested(QueuedAppVersion(appID: appID, version: NewAppVersion(versionString: number, platform: platform)))
        }
    }

    // MARK: - Versions

    var stage: StoreVersionStage {
        switch next {
        case .suggested: .notStarted
        case .draft: .writing
        case let .apple(version): StoreVersionStage(state: version.state)
        }
    }

    /// Nothing is on the App Store yet: this version is the app's first
    /// there.
    var isFirstVersion: Bool { live == nil }

    /// The next version exists, here or in App Store Connect.
    var isNextStarted: Bool { stage != .notStarted }

    /// "1.3", the version on the App Store.
    var liveNumber: String? { live?.versionString }

    /// "1.4", to name the next version in a sentence, started or not.
    var nextNumber: String { next.versionString }

    func number(on tab: StoreVersionTab) -> String? {
        switch tab {
        case .live: liveNumber
        case .next: nextNumber
        }
    }

    /// App Store Connect's version on a tab; nil on Next Version while it
    /// has none.
    func version(on tab: StoreVersionTab) -> StorePageVersion? {
        switch tab {
        case .live: live
        case .next: next.apple
        }
    }

    /// "iOS".
    var platformTitle: String { StorePageVersion.title(ofPlatform: platform) ?? platform }

    // MARK: - The Store Page

    /// "On the App Store" and "Next Version": a first version has only
    /// itself, so no tabs.
    var showsTabs: Bool { !isFirstVersion }

    /// The tab the Store Page opens on, and comes back to.
    var openingTab: StoreVersionTab {
        isFirstVersion || isNextStarted ? .next : .live
    }

    // MARK: - What can change

    /// The next version's own texts can change. One that isn't started yet
    /// starts with the first change.
    var canEditTexts: Bool { !stage.isWithApple }

    /// Whether `field` can change on `tab`: on the App Store only
    /// Promotional Text; in the next version what its state, and for name,
    /// subtitle and privacy policy URL its app info's, lets change.
    func canEdit(_ field: ListingField, on tab: StoreVersionTab) -> Bool {
        switch tab {
        case .live:
            return live != nil && field == .promotionalText
        case .next:
            guard field.applies(toFirstVersion: next.apple?.listingVersion.isFirstVersion ?? false) else { return false }
            return field.level == .app ? canEditAppInfo : canEditTexts
        }
    }

    /// The next version's app info: name, subtitle, privacy policy URL and
    /// categories. App Store Connect makes it with the version.
    var canEditAppInfo: Bool {
        guard next.apple != nil else { return true }
        return appInfoState?.isEditable ?? canEditTexts
    }

    /// The next version's screenshots and App Previews. Those of a version
    /// App Store Connect doesn't have yet go up once it does
    /// (`screenshotsWaitForPush`).
    var canEditScreenshots: Bool {
        next.apple?.state.takesScreenshots ?? true
    }

    /// App Store Connect has no next version to put screenshots in yet.
    var screenshotsWaitForPush: Bool { next.apple == nil }

    /// Whether a field of App Information's General page can change now.
    func canEdit(_ field: StoreVersionGeneralField) -> Bool {
        switch field {
        case .copyright, .primaryLanguage: true
        case .primaryCategory, .secondaryCategory: canEditAppInfo
        case .versionRelease, .contentRights: canEditTexts
        }
    }

    /// The number can still change: App Store Connect doesn't have the
    /// version.
    var canChangeNumber: Bool { next.apple == nil }

    /// Suggestions for the version's texts, screenshots and General page
    /// wait: Apple has it. They leave the badges, the Overview and Accept
    /// All, and come back when it can change again.
    var suggestionsWait: Bool { stage.isWithApple }

    // MARK: - What can be done with it

    /// Cancel Submission… is offered: App Store Connect's API takes a
    /// submission back while it waits for review or is in review.
    var canCancelSubmission: Bool { next.apple?.state.isWithAppReview ?? false }

    /// Release {version} Now is offered: approved, and the person's to
    /// release.
    var canRelease: Bool { stage == .approvedWaitingForPerson }
}
