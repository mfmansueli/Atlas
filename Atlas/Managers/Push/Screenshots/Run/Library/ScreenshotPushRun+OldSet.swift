//
//  ScreenshotPushRun+OldSet.swift
//  Atlas
//

import Foundation

/// The first push of a set that's still of the old type: Apple's guide
/// moves it by uploading each file to the App Asset Library, placing them
/// all and restoring their order. Until every one is on the page nothing in
/// the old set is touched, so nothing is lost or shown twice; then the old
/// screenshots are deleted.
extension ScreenshotPushRun {
    /// Moves the set with its new images. False when it stayed as it was.
    func moveOldSet(_ groupID: String) async -> Bool {
        sets[groupID]?.note = nil
        let new = uploads(in: groupID)
        guard new.allSatisfy({ items[$0].isCommitted && items[$0].isDeliveryConfirmed }) else {
            holdBack(new, in: groupID)
            return false
        }
        let kept = keptOldScreenshots(groupID)
        do {
            try await uploadOldScreenshots(kept, to: groupID)
            try await placeWholeSet(groupID, kept: kept)
        } catch {
            let failure = Self.notMoved(error)
            for index in new {
                items[index].isCommitted = false
                noteFailure(index, failure, replaces: true)
            }
            holdBack([], in: groupID)
            return false
        }
        librarySets[groupID]?.isMovingOldSet = false
        await deleteMoved(kept, from: groupID)
        return true
    }

    /// What the new images' rows say when the old set didn't move.
    private static func notMoved(_ error: any Error) -> any Error {
        switch error {
        case is CancellationError, is URLError, ScreenshotPushFailure.notPlacedYet: error
        case let ScreenshotPushFailure.processing(code): ScreenshotPushFailure.oldSetNotMoved(detail: code)
        case let failure as ScreenshotPushFailure: ScreenshotPushFailure.oldSetNotMoved(detail: failure.text(replaces: true))
        default: ScreenshotPushFailure.oldSetNotMoved(detail: describe(error))
        }
    }

    /// An image of the set didn't go, or Apple is still processing one: the
    /// others wait, uploaded, for a retry.
    private func holdBack(_ new: [Int], in groupID: String) {
        for index in new where items[index].isCommitted {
            items[index].isCommitted = false
            if items[index].isDeliveryConfirmed {
                items[index].status = .notSent(String(localized: "Waiting: another image in this set didn’t go.", comment: "kind:status · a screenshot push"))
            } else {
                noteFailure(index, ScreenshotPushFailure.notPlacedYet, replaces: showsLive(index))
            }
        }
        for index in items.indices where items[index].groupID == groupID && items[index].plan.content.isSetChange && items[index].status == .queued {
            items[index].status = .notSent(String(localized: "Waiting: another image in this set didn’t go.", comment: "kind:status · a screenshot push"))
        }
    }

    /// The old set's screenshots that stay: not replaced, not deleted. One
    /// with no image in App Store Connect has nothing to move.
    private func keptOldScreenshots(_ groupID: String) -> [LiveScreenshot] {
        guard let progress = sets[groupID] else { return [] }
        let leaving = Set(items.filter { $0.groupID == groupID && $0.plan.content != .reorder }.compactMap(\.plan.old?.id) + progress.group.extraLive.map(\.id))
        return (progress.group.liveSet?.oldTypeScreenshots ?? []).filter { shot in
            progress.order.contains(shot.id) && !leaving.contains(shot.id) && shot.missingImage != .noImage
        }
    }

    private func uploadOldScreenshots(_ kept: [LiveScreenshot], to groupID: String) async throws {
        guard let library = environment.library else { return }
        for shot in kept where librarySets[groupID]?.movedImages[shot.id] == nil {
            let data = try await environment.liveData(shot)
            let slot = sets[groupID]?.group.liveSet?.screenshots.firstIndex(of: shot) ?? 0
            // The checksum App Store Connect had for it, so Atlas still
            // knows the screenshots it made.
            let checksum = shot.checksum ?? ScreenshotPNG.checksum(data)
            let fileName = shot.fileName.isEmpty ? "screenshot-\(slot + 1).png" : shot.fileName
            let file = ScreenshotLibraryFile(data: data, size: shot.pixelSize, fileName: fileName, slot: slot, checksum: checksum)
            // Kept in the set after the wait, never across it.
            let uploaded = try await upload(file, to: groupID) { operations in
                for operation in operations {
                    try await library.upload(operation, data: data) { _ in }
                }
            }
            librarySets[groupID]?.movedImages[shot.id] = uploaded
        }
        for shot in kept {
            guard let image = librarySets[groupID]?.movedImages[shot.id] else { continue }
            do {
                try await waitUntilProcessed(image)
            } catch let failure as ScreenshotPushFailure {
                if case .processing = failure { librarySets[groupID]?.movedImages[shot.id] = nil }
                throw failure
            }
        }
    }

    private func waitUntilProcessed(_ image: ScreenshotPlacement) async throws {
        for check in 0..<max(1, environment.deliveryChecks) {
            if check > 0 { try await environment.sleep(environment.deliveryInterval) }
            if try await isProcessed(image) { return }
        }
        throw ScreenshotPushFailure.notPlacedYet
    }

    /// Places the kept screenshots and the new images in the order the set
    /// ends in. When one is refused, the ones placed come off again; what an
    /// earlier try couldn't take off goes first.
    private func placeWholeSet(_ groupID: String, kept: [LiveScreenshot]) async throws {
        let keptIDs = Set(kept.map(\.id))
        var placed: [LiveScreenshot.ID: LiveScreenshot.ID] = [:]
        do {
            if librarySets[groupID]?.placements.isEmpty == false { try await clearPage(groupID) }
            for place in finalPlaces(groupID) {
                switch place {
                case let .keep(id):
                    guard keptIDs.contains(id), let image = librarySets[groupID]?.movedImages[id] else { continue }
                    placed[id] = try await self.place(image, in: groupID)
                case let .upload(itemID):
                    guard let index = items.firstIndex(where: { $0.id == itemID }), let image = unplacedImage(items[index]) else { continue }
                    items[index].screenshotID = try await self.place(image, in: groupID)
                }
            }
            if let progress = sets[groupID], let setID = progress.setID {
                try await putInOrder(progress.order, setID: setID, groupID: groupID)
            }
        } catch {
            do {
                try await clearPage(groupID)
            } catch {
                sets[groupID]?.note = String(
                    localized: "Some new screenshots stayed on the page beside the old ones. Retry to finish.", comment: "kind:error · a screenshot push"
                )
            }
            for index in uploads(in: groupID) {
                items[index].screenshotID = nil
            }
            throw error
        }
        follow(placed, in: groupID)
    }

    /// What goes in each place: a set changed by hand or restored has it, another takes
    /// each new image's slot and what was live in the others.
    private func finalPlaces(_ groupID: String) -> [ScreenshotHandTarget] {
        guard let group = sets[groupID]?.group else { return [] }
        if let order = group.arrangement ?? group.restoredOrder { return order }
        let new = Dictionary(uploads(in: groupID).map { (items[$0].plan.cell.slot, items[$0].id) }) { first, _ in first }
        let live = group.liveSet?.screenshots ?? []
        return (0..<max(live.count, (new.keys.max() ?? -1) + 1)).compactMap { slot in
            if let itemID = new[slot] { return .upload(itemID: itemID) }
            return live.indices.contains(slot) ? .keep(liveID: live[slot].id) : nil
        }
    }

    /// The moved screenshots go by their placements from here on.
    private func follow(_ placed: [LiveScreenshot.ID: LiveScreenshot.ID], in groupID: String) {
        guard var group = sets[groupID]?.group, let set = librarySets[groupID] else { return }
        let screenshots = (group.liveSet?.screenshots ?? []).map { shot in
            guard let id = placed[shot.id] else { return shot }
            var shot = shot
            shot.placement = set.movedImages[shot.id]
            shot.id = id
            return shot
        }
        group.liveSet?.screenshots = screenshots
        func follow(_ place: ScreenshotHandTarget) -> ScreenshotHandTarget {
            guard case let .keep(liveID) = place, let id = placed[liveID] else { return place }
            return .keep(liveID: id)
        }
        group.arrangement = group.arrangement?.map(follow)
        group.restoredOrder = group.restoredOrder?.map(follow)
        sets[groupID]?.group = group
    }

    private func deleteMoved(_ kept: [LiveScreenshot], from groupID: String) async {
        for shot in kept {
            do {
                try await removeScreenshot(shot.id, from: groupID)
            } catch {
                sets[groupID]?.note = String(
                    localized: "The older copies couldn’t be deleted, so the set may show both for now.", comment: "kind:error · a screenshot push"
                )
            }
        }
    }
}
