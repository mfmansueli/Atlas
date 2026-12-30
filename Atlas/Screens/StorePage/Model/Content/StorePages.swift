//
//  StorePages.swift
//  Atlas
//

import Foundation

/// An app's store page on one platform as App Store Connect has it: the
/// version on the App Store and the next one, each with its own texts and
/// IDs. Read together, so the Store Page switches tabs without a request.
struct StorePages: Hashable, Sendable {
    /// Every version App Store Connect listed, all platforms, newest first.
    var versions: [StorePageVersion]
    var platform: String
    /// The version people see; nil before the first one is out.
    var live: StorePageContent?
    /// The version being prepared or with Apple; nil when App Store Connect
    /// has none.
    var next: StorePageContent?

    init(versions: [StorePageVersion], platform: String, live: StorePageContent? = nil, next: StorePageContent? = nil) {
        self.versions = versions
        self.platform = platform
        self.live = live
        self.next = next
    }

    /// The page most of Atlas means by "the store page": the next version's,
    /// else the live one's (as `StorePageServices.content(for:versionID:)`
    /// picks it).
    var preferred: StorePageContent? { next ?? live }

    /// The two versions of `platform` among `versions`: on the App Store,
    /// and on its way there. One in a state Atlas doesn't know counts as the
    /// next one only with a higher number than the live one's.
    static func pair(on platform: String?, in versions: [StorePageVersion]) -> (live: StorePageVersion?, next: StorePageVersion?) {
        let mine = versions.filter { $0.platformOrIOS == platform ?? StorePageVersion.iOSPlatform }
        let live = mine.first(where: \.state.isLive)
        let next = mine.first { version in
            guard !version.state.isLive else { return false }
            guard version.state == .unknown, let live else { return true }
            return NewAppVersion.isHigher(version.versionString, than: live.versionString)
        }
        return (live, next)
    }
}
