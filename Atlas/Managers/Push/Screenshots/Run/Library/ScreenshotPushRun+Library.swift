//
//  ScreenshotPushRun+Library.swift
//  Atlas
//

import Foundation

/// Sets in the App Asset Library, where Apple's API has iPhone Duo's
/// screenshots: each image is uploaded to the library once, then placed on
/// the language's page after Apple has processed it. What it replaces goes
/// only after that, as with the other sets.
extension ScreenshotPushRun {
    /// Finds the set in the library; false when it stays in an old set: a
    /// device that has them, an old set that's only losing or reordering
    /// screenshots, or an app whose reference data has no place for it.
    /// Screenshots on the page the push hasn't seen stop it.
    func openLibrarySet(_ groupID: String) async throws -> Bool {
        guard let library = environment.library, let group = sets[groupID]?.group, let displayClass = group.displayType.libraryDisplayClass,
              group.liveSet?.oldTypeScreenshots.isEmpty != false || uploads(in: groupID).isEmpty == false else { return false }
        let groups = try await screenshotRefData(library).placementGroups(for: ScreenshotPlacement.type, displayClass: displayClass)
        guard !groups.isEmpty else { return false }
        guard let localizationID = group.localizationID else {
            throw ScreenshotPushFailure.request(detail: String(localized: "\(group.locale.name) isn’t on this version in App Store Connect yet."))
        }
        let live = (group.liveSet?.screenshots ?? []).compactMap { shot in shot.placement.map { (shot.id, $0.group) } }
        let set = librarySets[groupID] ?? ScreenshotLibrarySet(
            localizationID: localizationID, groups: groups, placements: Dictionary(live) { first, _ in first },
            isMovingOldSet: group.liveSet?.oldTypeScreenshots.isEmpty == false
        )
        try await readPage(groupID, set: set, from: library)
        sets[groupID]?.setID = LiveScreenshotSet.libraryID(localizationID)
        return true
    }

    /// One image: keep a copy of what it replaces, make the PNG, upload it
    /// to the library and commit it. It's placed when Apple has processed
    /// it (`placeImages`).
    func sendLibraryImage(_ index: Int) async {
        let groupID = items[index].groupID
        let plan = items[index].plan
        let replaces = showsLive(index)
        guard let library = environment.library, let set = librarySets[groupID] else { return }
        do {
            try await keepCopy(index)
            if set.images[plan.id] == nil {
                let data: Data
                do {
                    data = try await environment.imageData(plan)
                } catch {
                    throw ScreenshotPushFailure.image
                }
                let checksum = ScreenshotPNG.checksum(data)
                items[index].status = .reserving
                let file = ScreenshotLibraryFile(
                    data: data, size: plan.pixelSize, fileName: plan.fileName, slot: plan.cell.slot, checksum: checksum
                )
                // Kept in the set after the wait, never across it: the upload
                // reads the sets too.
                let uploaded = try await upload(file, to: groupID) { operations in
                    try await self.uploadParts(index, operations: operations, data: data, library: library)
                    self.items[index].status = .committing
                }
                librarySets[groupID]?.images[plan.id] = uploaded
                items[index].checksum = checksum
            }
            guard let image = librarySets[groupID]?.images[plan.id] else { return }
            items[index].status = .committing
            items[index].isDeliveryConfirmed = try await isProcessed(image)
            items[index].isCommitted = true
            items[index].status = .done
        } catch {
            forget(error, item: plan.id, in: groupID)
            noteFailure(index, error, replaces: replaces)
        }
    }

    /// One check of an image in the library: whether Apple is still
    /// processing it. A failed one becomes a failed row.
    func isLibraryImageProcessing(_ index: Int, _ image: ScreenshotPlacement) async -> Bool {
        do {
            items[index].isDeliveryConfirmed = try await isProcessed(image)
            return !items[index].isDeliveryConfirmed
        } catch let failure as ScreenshotPushFailure {
            forget(failure, item: items[index].id, in: items[index].groupID)
            items[index].isCommitted = false
            noteFailure(index, failure, replaces: showsLive(index))
            return false
        } catch {
            return true
        }
    }

    /// The item's image in the library while it isn't on the page.
    func unplacedImage(_ item: ScreenshotUploadItem) -> ScreenshotPlacement? {
        item.screenshotID == nil ? librarySets[item.groupID]?.images[item.id] : nil
    }

    /// Whether the image is up and only waits for another one of its set, or
    /// is a delete or the order that waits for them all (in an Apple Watch set
    /// of an old size, for the new size's): Retry sends it on with the one
    /// that failed.
    func waitsForSet(_ item: ScreenshotUploadItem) -> Bool {
        guard case .notSent = item.status else { return false }
        if sets[item.groupID]?.group.replacement != nil { return true }
        guard librarySets[item.groupID] != nil else { return false }
        return item.plan.content.isSetChange || unplacedImage(item) != nil
    }

    func uploads(in groupID: String) -> [Int] {
        items.indices.filter { items[$0].groupID == groupID && !items[$0].plan.content.isSetChange }
    }

    // MARK: - The library

    /// Whether Apple has processed the image; throws when it couldn't.
    func isProcessed(_ image: ScreenshotPlacement) async throws -> Bool {
        guard let library = environment.library else { return false }
        let status = try await call { try await library.assetLibraryAssetState(AssetLibraryAsset(id: image.imageID, media: .image)) }
        if status.isFailed { throw ScreenshotPushFailure.processing(code: status.detailText ?? status.state ?? "FAILED") }
        return status.isReady
    }

    /// Reserves `file` in the library, sends its parts and commits it, in
    /// the group of the device that takes its size.
    func upload(
        _ file: ScreenshotLibraryFile, to groupID: String, parts: ([ScreenshotUploadOperation]) async throws -> Void
    ) async throws -> ScreenshotPlacement {
        guard let library = environment.library, let set = librarySets[groupID], let group = sets[groupID]?.group else { throw CancellationError() }
        let size = file.size ?? ProductPagesViewModel.pixelSize(of: file.data) ?? group.displayType.defaultPixelSize
        let refData = try await screenshotRefData(library)
        let fitting = refData.placementGroups(for: ScreenshotPlacement.type, pixelSize: size, isVideo: false).first(where: set.groups.contains)
        guard let fitting else { throw ScreenshotPushFailure.librarySize(size, device: group.displayType.title) }
        let libraryID = try await screenshotLibraryID(library, appID: group.appID)
        let name = ScreenshotLibraryName.name(locale: group.locale.code, slot: file.slot, checksum: file.checksum, suffix: environment.nameSuffix())
        let reservation = try await call {
            try await library.reserveAssetLibraryImage(
                libraryID: libraryID, fileName: file.fileName, fileSize: file.data.count, category: ScreenshotPlacement.category, referenceName: name
            )
        }
        try await parts(reservation.uploadOperations.sorted { $0.offset < $1.offset })
        try await call { try await library.commitAssetLibraryAsset(reservation.asset) }
        return ScreenshotPlacement(imageID: reservation.asset.id, group: fitting)
    }

    func screenshotRefData(_ library: any AssetLibraryPushing) async throws -> AssetLibraryRefData {
        if let libraryRefData { return libraryRefData }
        let read = try await call { try await library.assetLibraryRefData() }
        libraryRefData = read
        return read
    }

    private func screenshotLibraryID(_ library: any AssetLibraryPushing, appID: StoreApp.ID) async throws -> String {
        if let id = libraryIDs[appID] { return id }
        let id = try await call { try await library.assetLibraryID(appID: appID) }
        libraryIDs[appID] = id
        return id
    }

    /// An image Apple couldn't process can't be placed: a retry uploads it
    /// again.
    private func forget(_ error: any Error, item: ScreenshotPlanItem.ID, in groupID: String) {
        guard case ScreenshotPushFailure.processing = error else { return }
        librarySets[groupID]?.images[item] = nil
    }
}
