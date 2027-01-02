//
//  ScreenshotsContext+PlatformVersions.swift
//  Atlas
//

import Foundation

/// Apple Vision Pro screenshots belong to the app's visionOS version and
/// Mac screenshots to its macOS version, whose localizations App Store
/// Connect keeps apart from the iOS version's.
extension ScreenshotsContext {
    static let visionPlatform = "VISION_OS"
    static let macPlatform = "MAC_OS"

    /// The version open is the app's visionOS version itself.
    var isVisionVersion: Bool { platform == Self.visionPlatform }

    /// The localization a device's screenshots go in. A Mac app's own
    /// version takes Mac's, and a visionOS app's Apple Vision Pro's.
    func localizationID(for locale: StoreLocale, displayType: ScreenshotDisplayType) -> String? {
        switch displayType {
        case .visionPro: isVisionVersion ? localizations[locale] : visionLocalizations[locale]
        case .mac: isMacVersion ? localizations[locale] : macLocalizations[locale]
        default: localizations[locale]
        }
    }

    /// Why a device's screenshots can't change now, for the version they
    /// go on; nil when they can. Mac's go on the macOS version and Apple
    /// Vision Pro's on the visionOS one, whatever the iOS one's state.
    func editBlock(for displayType: ScreenshotDisplayType) -> String? {
        guard !followsVersion(displayType) else { return versionBlock }
        let isEditable = displayType == .mac ? macVersionIsEditable : visionVersionIsEditable
        guard isEditable == false else { return nil }
        return String(
            localized: "\(displayType.title) screenshots need a new version on that platform. Create it first.",
            comment: "kind:error · why a Mac's or Apple Vision Pro's screenshots can't be pushed: its version is on the App Store"
        )
    }

    /// Why the version open takes no screenshots; nil when it does, and
    /// when it's on the App Store: they go in the next one, which the push
    /// creates (`startsNextVersion`).
    var versionBlock: String? {
        guard !version.isEditable, let lockedVersion else { return nil }
        return Self.lockedReason(lockedVersion)
    }

    /// Why a version that isn't out yet takes no screenshots or App
    /// Previews.
    static func lockedReason(_ version: StorePageVersion) -> String {
        guard version.state != .readyForReview else {
            return String(
                localized: "\(version.versionString) is in a draft submission, which takes no images. Take it out of the draft first.",
                comment: "kind:error · why screenshots and App Previews can't be pushed: the version is Ready for Review"
            )
        }
        return String(
            localized: "Apple has version \(version.versionString). Its screenshots can change once it can.",
            comment: "kind:error · why screenshots can't be pushed while the version is in review"
        )
    }

    /// The device's screenshots go on the version open, not on another
    /// platform's.
    func followsVersion(_ displayType: ScreenshotDisplayType) -> Bool {
        switch displayType {
        case .visionPro: isVisionVersion
        case .mac: isMacVersion
        default: true
        }
    }

    // MARK: - The next version

    /// The version open is on the App Store and there's none after it yet:
    /// new screenshots go in the next one, which the push creates first.
    var startsNextVersion: Bool { !version.isEditable && lockedVersion == nil }

    /// The version after it, with the number Atlas would give it.
    var suggestedNextVersion: NewAppVersion {
        NewAppVersion(versionString: NewAppVersion.next(after: version.versionString), platform: platform)
    }

    /// The version new screenshots and App Previews start: the one being
    /// written on this Mac (its `draft`), else the one after what's on the
    /// App Store. Nil when App Store Connect has one already.
    func nextVersion(draft: QueuedAppVersion?) -> NewAppVersion? {
        guard startsNextVersion else { return nil }
        return draft?.version ?? suggestedNextVersion
    }

    /// The app has versions on several platforms, so a new one's row says
    /// which. Pages open the iOS version when there's one
    /// (`StorePageVersion.preferred`), so with another platform's open
    /// there's no iOS version to count.
    var hasSeveralPlatforms: Bool { (hasVisionVersion && !isVisionVersion) || (hasMacVersion && !isMacVersion) }

    /// The visionOS version that goes with `content`'s.
    static func visionVersionID(in content: StorePageContent) -> String? {
        versionID(platform: visionPlatform, in: content)
    }

    /// The macOS version that goes with `content`'s.
    static func macVersionID(in content: StorePageContent) -> String? {
        versionID(platform: macPlatform, in: content)
    }

    /// The `platform` version that goes with `content`'s: an editable one
    /// with the same version string, else the newest editable one, else
    /// the same version string, else the newest.
    static func versionID(platform: String, in content: StorePageContent) -> String? {
        let versions = content.versions
            .filter { $0.platform == platform }
            .sorted { ($0.createdDate ?? .distantPast) > ($1.createdDate ?? .distantPast) }
        let match = versions.filter { $0.versionString == content.version.versionString }
        return (match.first(where: \.isEditable) ?? versions.first(where: \.isEditable) ?? match.first ?? StorePageVersion.preferred(in: versions))?.id
    }

    /// Reads the visionOS and macOS versions' localizations with `load`,
    /// when the app has them.
    @MainActor
    mutating func readPlatformLocalizations(
        in content: StorePageContent,
        load: (String) async throws -> StorePageContent
    ) async {
        await readVisionLocalizations(in: content, load: load)
        await readMacLocalizations(in: content, load: load)
    }

    /// Reads the visionOS version's localizations with `load`, when the app
    /// has one apart from the version open. A failure leaves them empty:
    /// Apple Vision Pro screenshots then wait, and everything else still
    /// works.
    @MainActor
    mutating func readVisionLocalizations(
        in content: StorePageContent,
        load: (String) async throws -> StorePageContent
    ) async {
        guard !isVisionVersion, let id = Self.visionVersionID(in: content), id != content.version.id else { return }
        let loaded = try? await load(id)
        visionLocalizations = loaded?.ids.versionLocalizations ?? [:]
        visionVersionIsEditable = loaded?.version.state.takesScreenshots
    }

    /// Reads the macOS version's localizations with `load`, when the app has
    /// one apart from the version open. A failure leaves them empty: Mac
    /// screenshots then wait, and everything else still works.
    @MainActor
    mutating func readMacLocalizations(
        in content: StorePageContent,
        load: (String) async throws -> StorePageContent
    ) async {
        guard !isMacVersion, let id = Self.macVersionID(in: content), id != content.version.id else { return }
        let loaded = try? await load(id)
        macLocalizations = loaded?.ids.versionLocalizations ?? [:]
        macVersionIsEditable = loaded?.version.state.takesScreenshots
    }
}
