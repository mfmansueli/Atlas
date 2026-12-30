//
//  AppStoreConnectClient+LibraryScreenshots.swift
//  Atlas
//

import Foundation

/// Screenshots placed from the App Asset Library.
extension AppStoreConnectClient {
    /// `displayType`'s screenshots in the library, one set for each language
    /// that has any. The groups they're in come from Apple's reference data.
    /// Three requests say whether the library has any; only then is each
    /// language read.
    func libraryScreenshotSets(
        appID: StoreApp.ID, displayType: ScreenshotDisplayType, localizations: [StoreLocale: String]
    ) async throws -> [LiveScreenshotSet] {
        guard let displayClass = displayType.libraryDisplayClass, !localizations.isEmpty else { return [] }
        let refData = try await assetLibraryRefData()
        let groups = refData.placementGroups(for: ScreenshotPlacement.type, displayClass: displayClass)
        guard !groups.isEmpty else { return [] }
        let specIDs = refData.mappings.filter { $0.placementType == ScreenshotPlacement.type && groups.contains($0.placementGroup) }.flatMap(\.specIDs)
        let images = try await fetch(AssetLibraryRequests.screenshotImagesPath(libraryID: assetLibraryID(appID: appID), specIDs: specIDs))
        guard try AssetLibraryRequests.hasImages(in: images.data) else { return [] }
        let sets = try await ConcurrentReads.map(localizations.sorted { $0.key.code < $1.key.code }) { locale, id in
            let data = try await self.fetch(AssetLibraryRequests.screenshotPlacementsPath(localizationID: id, groups: groups)).data
            let screenshots = try AssetLibraryRequests.placedScreenshots(in: data, groups: groups)
            return LiveScreenshotSet(id: LiveScreenshotSet.libraryID(id), locale: locale.code, displayType: displayType, screenshots: screenshots)
        }
        return sets.filter { !$0.screenshots.isEmpty }
    }
}
