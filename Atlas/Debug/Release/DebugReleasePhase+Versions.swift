//
//  DebugReleasePhase+Versions.swift
//  Atlas
//

#if DEBUG
import Foundation

// Lumen Journal's versions in each phase, as App Store Connect would list
// them. The Store Page, App Information, the summaries and the release card
// of a DEBUG scene all read them here, so they agree.
extension DebugReleasePhase {
    /// Newest first: 1.4 and the 1.3 it replaces, or the one that's there.
    var versions: [StorePageVersion] {
        switch self {
        case .prepare, .waiting, .review, .pending, .rejected, .processing, .accepted: [version, DebugStorePageContent.liveVersion]
        case .prepareWithMac: [version, DebugStorePageContent.liveVersion, DebugStorePageContent.macVersion]
        case .phased, .paused, .live, .notStarted, .first: [version]
        }
    }

    /// The version the release card follows.
    var version: StorePageVersion {
        switch self {
        case .notStarted: DebugStorePageContent.liveVersion
        case .first: DebugStorePageContent.firstVersion
        default: StorePageVersion(
                id: DebugStorePageContent.editableVersionID,
                listingVersion: ListingVersion(DebugReleaseData.versionString, state: ListingVersionState(apiValue: state)), platform: "IOS"
            )
        }
    }

    /// The state of the app info that goes with `version`.
    func appInfoState(of version: StorePageVersion) -> AppInfoState {
        version.state.isLive ? .readyForDistribution : AppInfoState(apiValue: state)
    }

    /// The version a page reads: `id`'s, else the one it opens on.
    func version(id: StorePageVersion.ID?) -> StorePageVersion {
        versions.first { $0.id == id } ?? StorePageVersion.preferred(in: versions) ?? version
    }
}
#endif
