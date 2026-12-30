//
//  StoreVersionFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Versions by number and state, contexts from them, and texts written for
/// a next version App Store Connect doesn't have, over the fixture app's
/// live 1.9.
@MainActor
enum StoreVersionFixtures {
    static let appID = StorePageContentFixtures.app.id
    static let client = ChangeSource.assistant(client: "Claude Code")

    static let live = version("1.3", .readyForDistribution)

    static func version(_ number: String, _ state: ListingVersionState, platform: String = "IOS", isFirst: Bool = false) -> StorePageVersion {
        StorePageVersion(
            id: "\(platform)-\(number)", listingVersion: ListingVersion(number, state: state, isFirstVersion: isFirst), platform: platform
        )
    }

    /// 1.4 in `state` over the live 1.3.
    static func context(_ state: ListingVersionState, appInfoState: AppInfoState? = nil) -> StoreVersionContext {
        StoreVersionContext(appID: appID, platform: "IOS", versions: [version("1.4", state), live], appInfoState: appInfoState)
    }

    /// 1.3 alone, with 1.4 started on this Mac when `isStarted`.
    static func liveOnly(isStarted: Bool = false) -> StoreVersionContext {
        let draft = QueuedAppVersion(appID: appID, version: NewAppVersion(versionString: "1.4", platform: "IOS"))
        return StoreVersionContext(appID: appID, platform: "IOS", versions: [live], draft: isStarted ? draft : nil)
    }

    /// A store that read `versions`, over `queue`.
    static func store(_ versions: [StorePageVersion] = [live], queue: ChangeQueue) -> StoreVersionStore {
        let store = StoreVersionStore(queue: queue)
        store.note(versions: versions, for: appID)
        return store
    }

    /// `value` in a field of `version`, which App Store Connect doesn't
    /// have, as the Store Page queues it.
    static func text(
        _ value: String, _ field: ListingField = .subtitle, in locale: StoreLocale = .englishUS, for version: QueuedAppVersion, source: ChangeSource = .you
    ) -> PendingChange {
        let content = version.storePageContent(from: StorePageContentFixtures.liveOnly)
        var listing = content.listing()
        listing.update(field, in: locale) { draft in
            if source == .you { draft.edit(value) } else { draft.acceptSuggestion(value, from: source) }
        }
        let builder = ListingChangeBuilder(appID: version.appID, ids: content.ids, versionString: version.versionString)
        return version.tie(builder.changes(for: listing)[0])
    }

    /// Both versions with their texts, 2.0 in `state`.
    static func pages(_ state: ListingVersionState = .prepareForSubmission) -> StorePages {
        let next = StorePageVersion(id: "v2", listingVersion: ListingVersion("2.0", state: state), platform: "IOS")
        let versions = [next, StorePageContentFixtures.liveVersion]
        var pages = StorePages(versions: versions, platform: "IOS", live: StorePageContentFixtures.live, next: StorePageContentFixtures.editable)
        pages.live?.versions = versions
        pages.next?.versions = versions
        pages.next?.version = next
        return pages
    }

    /// Only the live 1.9.
    static var livePages: StorePages {
        StorePages(versions: [StorePageContentFixtures.liveVersion], platform: "IOS", live: StorePageContentFixtures.liveOnly)
    }
}
