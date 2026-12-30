//
//  ScreenshotPushRun+LibraryPage.swift
//  Atlas
//

import Foundation

/// What the page has now, compared with what the push knows of it.
extension ScreenshotPushRun {
    /// Brings `set` up to date with the page. A request whose answer never
    /// came may have gone through all the same: a placement of an image this
    /// push uploaded joins the set, and one of its own that's gone leaves
    /// it. Any other difference is a change the push wasn't planned with.
    func readPage(_ groupID: String, set known: ScreenshotLibrarySet, from library: any AssetLibraryPushing) async throws {
        guard let group = sets[groupID]?.group else { return }
        var set = known
        let onPage = try await call {
            try await library.assetLibraryPlacements(localizationID: set.localizationID, placementType: ScreenshotPlacement.type, placementGroup: nil)
        }.filter { set.groups.contains($0.placementGroup ?? "") }
        let new = onPage.filter { set.placements[$0.id] == nil }
        let gone = Set(set.placements.keys).subtracting(onPage.map(\.id))
        let live = Set(group.liveSet?.screenshots.map(\.id) ?? [])
        guard new.allSatisfy(set.isOwn), gone.isDisjoint(with: live) else { throw Self.newScreenshots(group) }
        for id in gone {
            set.placements[id] = nil
        }
        sets[groupID]?.order.removeAll(where: gone.contains)
        for placement in new {
            set.placements[placement.id] = placement.placementGroup
            sets[groupID]?.order.append(placement.id)
            guard !set.isMovingOldSet else { continue }
            for index in uploads(in: groupID) where set.images[items[index].id]?.imageID == placement.assetID {
                items[index].screenshotID = placement.id
            }
        }
        librarySets[groupID] = set
    }

    /// Takes off everything a move of an old set has placed so far,
    /// including what the page has without the push knowing.
    func clearPage(_ groupID: String) async throws {
        guard let library = environment.library, let set = librarySets[groupID], set.isMovingOldSet else { return }
        try await readPage(groupID, set: set, from: library)
        for id in librarySets[groupID]?.placements.keys.sorted() ?? [] {
            try await removeScreenshot(id, from: groupID)
        }
    }
}
