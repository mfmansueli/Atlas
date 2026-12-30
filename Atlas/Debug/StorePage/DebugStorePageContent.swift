//
//  DebugStorePageContent.swift
//  Atlas
//

#if DEBUG
import Foundation

/// `StorePageSampleData` dressed as App Store Connect would return it: the
/// Lumen Journal versions with made-up resource IDs, the in-app texts, and
/// the queued changes a scene starts with.
enum DebugStorePageContent {
    static let editableVersionID = "lumen-v14"
    static let liveVersionID = "lumen-v13"
    /// The app info being prepared with 1.4, and the one on the App Store.
    static let appInfoID = "lumen-info-next"
    static let liveAppInfoID = "lumen-info"

    static let editableVersion = StorePageVersion(id: editableVersionID, listingVersion: StorePageSampleData.editableVersion, platform: "IOS")
    static let liveVersion = StorePageVersion(id: liveVersionID, listingVersion: StorePageSampleData.liveVersion, platform: "IOS")
    /// The Mac's version, for an app on two platforms.
    static let macVersion = StorePageVersion(
        id: "lumen-mac-v21", listingVersion: ListingVersion("2.1", state: .readyForDistribution), platform: "MAC_OS"
    )
    static let firstVersion = StorePageVersion(
        id: "lumen-v10", listingVersion: ListingVersion("1.0", state: .prepareForSubmission, isFirstVersion: true), platform: "IOS"
    )

    /// Lumen Journal's store page for `versionID`, with its versions in
    /// `phase`: 1.4 being prepared by default.
    static func lumen(versionID: String?, phase: DebugReleasePhase = .prepare) -> StorePageContent {
        let version = phase.version(id: versionID)
        let listing = version.state.isLive ? StorePageSampleData.liveListing : StorePageSampleData.fetchedListing
        return content(appName: StorePageSampleData.appName, versions: phase.versions, version: version, listing: listing)
    }

    /// Any other sample app: its released version only, with Lumen's texts.
    static func released(appName: String, versionString: String) -> StorePageContent {
        let version = StorePageVersion(
            id: "version-\(versionString)",
            listingVersion: ListingVersion(versionString, state: .readyForDistribution),
            platform: "IOS"
        )
        return content(appName: appName, versions: [version], version: version, listing: StorePageSampleData.liveListing)
    }

    /// The pending changes `listing`'s edits make, as if queued earlier.
    static func pendingChanges(for listing: StoreListing, appID: StoreApp.ID = DebugFixtures.AppID.lumen) -> [PendingChange] {
        let content = lumen(versionID: editableVersionID)
        return ListingChangeBuilder(appID: appID, ids: content.ids, versionString: content.version.versionString).changes(for: listing)
    }

    /// The Japanese keywords were accepted machine translation and pushed
    /// without review, so this Mac still tags them.
    static var machineTranslationTags: [String: [String: String]] {
        let key = ListingFieldKey(.japanese, .keywords)
        let text = StorePageSampleData.remoteTexts[.japanese]?[.keywords] ?? ""
        let scope = MachineTranslationScope.version(editableVersionID)
        return [InMemoryMachineTranslationStore.key(DebugFixtures.AppID.lumen, scope): [key.id: text]]
    }

    /// The subscription group, two subscriptions and a lifetime purchase.
    static var inAppTexts: InAppTextsContent {
        let texts = StorePageSampleData.inAppRemoteTexts
        var groupLocalizations: [StoreLocale: String] = [:]
        var productLocalizations: [String: [StoreLocale: String]] = [:]
        for (locale, columns) in texts {
            if columns["group.name"] != nil { groupLocalizations[locale] = "group-\(locale.code)" }
            for product in StorePageSampleData.products where columns.keys.contains(where: { $0.hasPrefix(product.id + ".") }) {
                productLocalizations[product.id, default: [:]][locale] = "\(product.id)-\(locale.code)"
            }
        }
        return InAppTextsContent(
            products: StorePageSampleData.products,
            texts: texts,
            groups: [.only("lumen-plus-group", name: "Lumen Plus")],
            groupLocalizations: [InAppTextGroup.onlyKey: groupLocalizations],
            productResourceIDs: Dictionary(uniqueKeysWithValues: StorePageSampleData.products.map { ($0.id, "resource-\($0.id)") }),
            productLocalizations: productLocalizations,
            editableVersions: Dictionary(uniqueKeysWithValues: [(InAppTextGroup.onlyKey, "lumen-plus-group-v1")]
                + StorePageSampleData.products.map { ($0.id, "\($0.id)-v1") }),
            reviewNotes: Dictionary(uniqueKeysWithValues: StorePageSampleData.products.map {
                ($0.id, "Buy it in Settings → Lumen Plus with a sandbox account. It unlocks unlimited photos and weekly reflections.")
            }),
            productStates: Dictionary(uniqueKeysWithValues: StorePageSampleData.products.map { ($0.id, "APPROVED") })
        )
    }

    private static func content(appName: String, versions: [StorePageVersion], version: StorePageVersion, listing: StoreListing) -> StorePageContent {
        let appInfoID = version.state.isLive ? liveAppInfoID : appInfoID
        var ids = ListingResourceIDs(versionID: version.id, appInfoID: appInfoID)
        var texts: [StoreLocale: [ListingField: String]] = [:]
        for locale in listing.locales {
            ids.versionLocalizations[locale] = "\(version.id)-\(locale.code)"
            ids.appInfoLocalizations[locale] = "\(appInfoID)-\(locale.code)"
            texts[locale] = listing.localeListing(locale).map { localeListing in
                Dictionary(uniqueKeysWithValues: ListingField.allCases.compactMap { field in
                    let value = localeListing.value(field)
                    return value.isEmpty ? nil : (field, value)
                })
            }
        }
        return StorePageContent(
            appName: appName,
            primaryLocale: listing.primaryLocale,
            versions: versions,
            version: version,
            locales: listing.locales,
            texts: texts,
            ids: ids,
            appInfoState: AppInfoState(apiValue: version.state.rawValue)
        )
    }
}
#endif
