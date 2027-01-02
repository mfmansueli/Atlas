//
//  ScreenshotPushRun+Sets.swift
//  Atlas
//

import Foundation

extension ScreenshotPushRun {
    /// Runs every set with queued images, `concurrentSets` uploading at a
    /// time. A set whose images are up waits for Apple's processing (then
    /// deletes what they replaced and puts it in order) without holding a
    /// place: the next set starts uploading meanwhile.
    ///
    /// An Apple Watch set of an old size only loses screenshots, and goes
    /// after every other one: the new size's are there by then, in every
    /// language.
    func sendQueuedSets() async {
        let queued = groupOrder.filter { id in items.contains { $0.groupID == id && $0.status == .queued } }
        let leaving = queued.filter { sets[$0]?.group.replacement != nil }
        await sendSets(queued.filter { sets[$0]?.group.replacement == nil })
        guard !leaving.isEmpty else { return }
        if haltStatus == nil { await confirmNewSizes(before: leaving) }
        await sendSets(leaving)
    }

    private func sendSets(_ groupIDs: [String]) async {
        await withTaskGroup(of: String?.self) { group in
            var pending = groupIDs.makeIterator()
            for _ in 0..<max(1, environment.concurrentSets) {
                guard let id = pending.next() else { break }
                group.addTask { await self.uploadSet(id) ? id : nil }
            }
            // A set's uploads ended (its id when it goes on to its finish),
            // or a finish did (nil): only the first frees a place.
            while let uploaded = await group.next() {
                guard let uploaded else { continue }
                group.addTask {
                    await self.finishSet(uploaded)
                    return nil
                }
                if let id = pending.next() { group.addTask { await self.uploadSet(id) ? id : nil } }
            }
        }
    }

    /// One set's uploads: create it if needed and send its images one by
    /// one. True when it goes on to `finishSet`.
    func uploadSet(_ groupID: String) async -> Bool {
        let indices = items.indices.filter { items[$0].groupID == groupID && items[$0].status == .queued }
        guard !indices.isEmpty else { return false }
        if needsOpening(groupID), await !openSet(groupID, for: indices) { return false }
        for index in indices {
            if let halt = haltStatus {
                items[index].status = halt
                continue
            }
            // Deletes and the new order wait for the set's uploads.
            guard !items[index].plan.content.isSetChange else { continue }
            if librarySets[groupID] == nil { await sendImage(index) } else { await sendLibraryImage(index) }
        }
        return true
    }

    /// Finds the set or makes it, in the version and the place it goes;
    /// false when it can't, with why on every image.
    private func openSet(_ groupID: String, for indices: [Int]) async -> Bool {
        if let halt = haltStatus {
            for index in indices { items[index].status = halt }
            return false
        }
        do {
            try await moveToNextVersion(groupID)
            if try await !openLibrarySet(groupID), sets[groupID]?.setID == nil { try await createSet(groupID) }
            return true
        } catch {
            for index in indices { items[index].status = status(for: error, replaces: showsLive(index)) }
            return false
        }
    }

    /// No set yet, one in a version still to be made, or one that goes in
    /// the App Asset Library.
    private func needsOpening(_ groupID: String) -> Bool {
        guard let progress = sets[groupID], progress.setID != nil else { return true }
        return progress.group.waitsForVersion || progress.group.displayType.libraryDisplayClass != nil
    }

    private func createSet(_ groupID: String) async throws {
        guard let group = sets[groupID]?.group else { return }
        guard let localizationID = group.localizationID else {
            throw ScreenshotPushFailure.request(detail: String(localized: "\(group.locale.name) isn’t on this version in App Store Connect yet."))
        }
        do {
            let response = try await send(ScreenshotUploadRequests.createSet(
                displayType: group.displayType, watchType: group.watchType, localizationID: localizationID
            ))
            sets[groupID]?.setID = try ScreenshotUploadRequests.createdID(in: response.data)
        } catch let error as AppStoreConnectError where error.isStateError {
            try await useExistingSet(groupID, group: group, localizationID: localizationID, refusal: error)
        }
    }

    /// App Store Connect refused a new set because the locale has one
    /// already, made since the push was planned or left empty by an
    /// upload that never finished: an empty one is filled; one with
    /// screenshots the push hasn't seen is left alone.
    private func useExistingSet(_ groupID: String, group: ScreenshotPlanGroup, localizationID: String, refusal: AppStoreConnectError) async throws {
        let path = ScreenshotUploadRequests.setsPath(localizationID: localizationID, displayType: group.displayType, watchType: group.watchType)
        let response = try await fetch(path)
        guard let existing = try ScreenshotUploadRequests.existingSet(
            in: response.data, displayType: group.displayType, watchType: group.watchType
        ) else { throw refusal }
        guard existing.screenshotCount == 0 else {
            throw Self.newScreenshots(group)
        }
        sets[groupID]?.setID = existing.id
    }

    /// The page has screenshots the push wasn't planned with.
    static func newScreenshots(_ group: ScreenshotPlanGroup) -> ScreenshotPushFailure {
        .request(detail: String(localized: """
        App Store Connect has new \(group.displayType.title) screenshots for \(group.locale.name). Refresh, review \
        and push again.
        """))
    }

    /// After a set's images: put the library's on the page, delete the
    /// screenshots the committed ones replace (and, for a restore, the others
    /// Atlas put there since), then reorder.
    func finishSet(_ groupID: String) async {
        await confirmDelivery(groupID)
        if librarySets[groupID] != nil {
            guard await placeImages(groupID) else { return }
        }
        await deleteReplaced(groupID)
        if sets[groupID]?.group.isHand == true {
            await finishHandSet(groupID)
            return
        }
        let committed = items.indices.filter { items[$0].groupID == groupID && items[$0].isCommitted }
        guard !committed.isEmpty, let group = sets[groupID]?.group else { return }
        for extra in group.extraLive where sets[groupID]?.order.contains(extra.id) == true {
            do {
                try await keepExtra(extra, position: group.liveSet?.screenshots.firstIndex(of: extra) ?? 0, groupID: groupID)
                try await removeScreenshot(extra.id, from: groupID)
            } catch {
                sets[groupID]?.note = String(
                    localized: "A screenshot added since couldn’t be removed from the restored set.", comment: "kind:error · a screenshot push"
                )
            }
        }
        await reorder(groupID)
    }

    /// Deletes the screenshots the set's committed images replace, once
    /// Apple has processed each new one; one still processing keeps its
    /// old one beside it.
    func deleteReplaced(_ groupID: String) async {
        let committed = items.indices.filter { items[$0].groupID == groupID && items[$0].isCommitted }
        for index in committed where !items[index].isOldDeleted {
            guard let old = items[index].plan.old, sets[groupID]?.order.contains(old.id) == true else { continue }
            let processing = String(localized: "Still processing. The old screenshot stays beside it for now.")
            guard items[index].isDeliveryConfirmed else {
                items[index].note = processing
                continue
            }
            do {
                try await removeScreenshot(old.id, from: groupID)
                items[index].isOldDeleted = true
                // Said while an added image made room, before Apple finished.
                if items[index].note == processing { items[index].note = nil }
            } catch {
                items[index].note = String(localized: "The old screenshot couldn’t be deleted, so the set shows both for now.")
            }
        }
    }

    /// Puts the set in slot order, when it isn't already.
    private func reorder(_ groupID: String) async {
        guard let progress = sets[groupID], let setID = progress.setID else { return }
        var committed: [Int: String] = [:]
        for item in items where item.groupID == groupID && item.isCommitted {
            if let id = item.screenshotID { committed[item.plan.cell.slot] = id }
        }
        let desired = if let restoredOrder = progress.group.restoredOrder {
            ScreenshotSetProgress.handOrder(restoredOrder, order: progress.order) { itemID in
                items.first { $0.id == itemID && $0.isCommitted }?.screenshotID
            }
        } else {
            progress.desiredOrder(committed: committed)
        }
        guard desired != progress.order else { return }
        do {
            try await putInOrder(desired, setID: setID, groupID: groupID)
            sets[groupID]?.order = desired
        } catch {
            sets[groupID]?.note = Self.notReordered(error)
        }
    }

    /// Keeps a screenshot a restore takes out of its set; one
    /// with no image in App Store Connect has nothing to keep.
    private func keepExtra(_ screenshot: LiveScreenshot, position: Int, groupID: String) async throws {
        guard let group = sets[groupID]?.group else { return }
        let data: Data
        do {
            data = try await environment.liveData(screenshot)
        } catch LiveScreenshotImageError.noImage {
            return
        }
        let image = ScreenshotBackupImage(
            backupID: backupID, locale: group.locale.code, displayType: group.displayType, position: position, liveID: screenshot.id,
            fileName: screenshot.fileName, checksum: screenshot.checksum, pixelSize: screenshot.pixelSize, origin: .uploadedByHand,
            watchType: group.watchType, setBefore: group.liveSet?.screenshots.map(ScreenshotBackupImage.Neighbor.init)
        )
        try environment.backups.keep(data, as: image, appID: group.appID, date: date)
    }
}
