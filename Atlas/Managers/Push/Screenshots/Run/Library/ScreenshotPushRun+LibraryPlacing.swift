//
//  ScreenshotPushRun+LibraryPlacing.swift
//  Atlas
//

import Foundation

/// Putting a set's processed images on the page.
extension ScreenshotPushRun {
    /// Places the set's images; true when what they replace can go. The
    /// first push after the old sets moves the whole set.
    func placeImages(_ groupID: String) async -> Bool {
        if librarySets[groupID]?.isMovingOldSet == true { return await moveOldSet(groupID) }
        for index in uploads(in: groupID).sorted(by: { items[$0].plan.cell.slot < items[$1].plan.cell.slot }) where items[index].isCommitted {
            guard let image = unplacedImage(items[index]) else { continue }
            let replaces = showsLive(index)
            do {
                guard items[index].isDeliveryConfirmed else { throw ScreenshotPushFailure.notPlacedYet }
                try await makeLibraryRoom(index, for: image)
                items[index].screenshotID = try await place(image, in: groupID)
            } catch {
                items[index].isCommitted = false
                noteFailure(index, error, replaces: replaces)
            }
        }
        return true
    }

    /// Shows `image` on the language's page, after what's there.
    func place(_ image: ScreenshotPlacement, in groupID: String) async throws -> LiveScreenshot.ID {
        guard let library = environment.library, let set = librarySets[groupID] else { throw CancellationError() }
        let placement = try await call {
            try await library.createAssetLibraryPlacement(
                placementType: ScreenshotPlacement.type, placementGroup: image.group,
                asset: AssetLibraryAsset(id: image.imageID, media: .image), localizationID: set.localizationID
            )
        }
        librarySets[groupID]?.placements[placement.id] = image.group
        sets[groupID]?.order.append(placement.id)
        return placement.id
    }

    /// A full group takes no new placement: a screenshot the set deletes
    /// anyway goes first, or the one this image replaces. The new one is
    /// processed already, and Activity can restore the old.
    private func makeLibraryRoom(_ index: Int, for image: ScreenshotPlacement) async throws {
        let groupID = items[index].groupID
        let limit = libraryRefData?.groupLimit(placementType: ScreenshotPlacement.type, placementGroup: image.group) ?? Self.setCapacity
        let isFull = { self.librarySets[groupID]?.placements.values.count { $0 == image.group } ?? 0 >= limit }
        guard isFull() else { return }
        if await deleteOneForRoom(groupID), !isFull() { return }
        guard let old = items[index].plan.old, sets[groupID]?.order.contains(old.id) == true else { throw ScreenshotPushFailure.setFull }
        try await removeScreenshot(old.id, from: groupID)
        items[index].isOldDeleted = true
    }

    /// Deletes a screenshot of the set, wherever it is, and takes it out
    /// of the order. A placement's image stays in the library.
    func removeScreenshot(_ id: LiveScreenshot.ID, from groupID: String) async throws {
        if let library = environment.library, librarySets[groupID]?.placements[id] != nil {
            do {
                try await call { try await library.deleteAssetLibraryPlacement(id: id) }
            } catch AppStoreConnectError.notFound {
                // It's gone already.
            }
            librarySets[groupID]?.placements[id] = nil
        } else {
            _ = try await send(ScreenshotUploadRequests.delete(screenshotID: id))
        }
        sets[groupID]?.order.removeAll { $0 == id }
    }

    /// Puts the set's screenshots in this order, each group on its own.
    func putInOrder(_ ids: [LiveScreenshot.ID], setID: String, groupID: String) async throws {
        guard let library = environment.library, let set = librarySets[groupID] else {
            _ = try await send(ScreenshotUploadRequests.reorder(setID: setID, screenshotIDs: ids))
            return
        }
        for group in set.groups {
            let placed = ids.filter { set.placements[$0] == group }
            guard placed.count > 1 else { continue }
            try await call { try await library.orderAssetLibraryPlacements(placed, placementGroup: group, localizationID: set.localizationID) }
        }
    }
}
