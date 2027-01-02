//
//  ScreenshotPushRun+Images.swift
//  Atlas
//

import Foundation

extension ScreenshotPushRun {
    /// One image: keep a copy of the live one, make the PNG, reserve,
    /// upload the parts, commit and check. A failure deletes the
    /// reservation and leaves the live screenshot alone.
    func sendImage(_ index: Int) async {
        let groupID = items[index].groupID
        let replaces = showsLive(index)
        do {
            try await keepCopy(index)
            let data: Data
            do {
                data = try await environment.imageData(items[index].plan)
            } catch {
                throw ScreenshotPushFailure.image
            }
            try await makeRoom(index)
            items[index].status = .reserving
            let setID = sets[groupID]?.setID ?? ""
            let reserved = try await send(ScreenshotUploadRequests.reserve(fileName: items[index].plan.fileName, fileSize: data.count, setID: setID))
            let (id, operations) = try ScreenshotUploadRequests.reservation(in: reserved.data)
            items[index].screenshotID = id
            sets[groupID]?.order.append(id)
            try await uploadParts(index, operations: operations, data: data)
            items[index].status = .committing
            let checksum = ScreenshotPNG.checksum(data)
            _ = try await send(ScreenshotUploadRequests.commit(screenshotID: id, checksum: checksum))
            let state = try await fetch(ScreenshotUploadRequests.statusPath(screenshotID: id))
            let delivery = ScreenshotUploadRequests.deliveryState(in: state.data)
            if let delivery, delivery.isFailed {
                throw ScreenshotPushFailure.processing(code: delivery.errorCode ?? delivery.state)
            }
            items[index].isDeliveryConfirmed = delivery?.isComplete == true
            items[index].checksum = checksum
            items[index].isCommitted = true
            items[index].status = .done
        } catch {
            await dropReservation(index)
            noteFailure(index, error, replaces: replaces)
        }
    }

    /// The row's status for a failed image. A full set had to lose the old
    /// screenshot before the new one could be reserved, so the row says
    /// that instead of "the live screenshot stays".
    func noteFailure(_ index: Int, _ error: any Error, replaces: Bool) {
        let removed = items[index].isOldDeleted
        items[index].status = status(for: error, replaces: replaces && !removed)
        guard removed else { return }
        items[index].note = items[index].backup == nil
            ? String(localized: "The current screenshot was removed to make room in the full set.", comment: "kind:error · a screenshot push")
            : String(
                localized: "The current screenshot was removed to make room in the full set. Restore it from Activity.",
                comment: "kind:error · a screenshot push"
            )
    }

    /// Whether something live shows in the image's place while it fails:
    /// the screenshot it replaces, or for a new set the primary locale's.
    func showsLive(_ index: Int) -> Bool {
        items[index].plan.old != nil || sets[items[index].groupID]?.group.liveSet == nil
    }

    /// Downloads the live screenshot this image replaces and keeps it in
    /// the push's backup, once. One with no image in App Store Connect has
    /// nothing to keep, so it's replaced without a copy; one still
    /// processing isn't replaced yet.
    func keepCopy(_ index: Int) async throws {
        let item = items[index]
        guard let old = item.plan.old, item.backup == nil, let group = sets[item.groupID]?.group else { return }
        items[index].status = .keepingCopy
        let data: Data
        do {
            data = try await environment.liveData(old)
        } catch LiveScreenshotImageError.noImage {
            items[index].note = String(
                localized: "Nothing to keep: the current screenshot had no image in App Store Connect.",
                comment: "kind:description · a screenshot push"
            )
            return
        } catch LiveScreenshotImageError.stillProcessing {
            throw ScreenshotPushFailure.liveStillProcessing
        } catch {
            throw ScreenshotPushFailure.keepingCopy(detail: Self.describe(error))
        }
        let image = ScreenshotBackupImage(
            backupID: backupID, locale: group.locale.code, displayType: group.displayType, position: item.plan.cell.slot,
            liveID: old.id, fileName: old.fileName, checksum: old.checksum, pixelSize: old.pixelSize, origin: item.plan.oldOrigin,
            watchType: group.watchType, setBefore: group.liveSet?.screenshots.map(ScreenshotBackupImage.Neighbor.init)
        )
        do {
            try environment.backups.keep(data, as: image, appID: item.appID, date: date)
        } catch {
            throw ScreenshotPushFailure.keepingCopy(detail: Self.describe(error))
        }
        items[index].backup = image
    }

    /// A full set takes no new screenshot: this image's old one goes first
    /// (it's kept already, and Activity can restore it). An image that
    /// replaces nothing waits instead for the ones sent before it, which
    /// stand beside their old screenshots until Apple processes them, and
    /// their old ones go: Alba's 1.1.0 push filled each 5-screenshot set
    /// with 5 new ones that way, and the sixth failed in every language.
    /// Still full after that, the image fails.
    private func makeRoom(_ index: Int) async throws {
        let groupID = items[index].groupID
        guard let order = sets[groupID]?.order, order.count >= Self.setCapacity else { return }
        // A set changed by hand that's full loses one it deletes anyway.
        if await deleteOneForRoom(groupID) { return }
        if let old = items[index].plan.old, order.contains(old.id) {
            try await removeScreenshot(old.id, from: groupID)
            items[index].isOldDeleted = true
            return
        }
        await confirmDelivery(groupID)
        await deleteReplaced(groupID)
        guard (sets[groupID]?.order.count ?? 0) < Self.setCapacity else { throw ScreenshotPushFailure.setFull }
    }

    /// The parts one by one, the percentage moving as their bytes go out;
    /// `library` sends them for an image of the App Asset Library.
    func uploadParts(
        _ index: Int, operations: [ScreenshotUploadOperation], data: Data, library: (any AssetLibraryPushing)? = nil
    ) async throws {
        items[index].status = .uploading(0)
        for (offset, operation) in operations.enumerated() {
            let before = operation.offset
            do {
                let progress: @Sendable (Int64) -> Void = { [weak self] sent in
                    Task { @MainActor in self?.noteSent(index, bytes: before + Int(sent), of: data.count) }
                }
                if let library {
                    try await library.upload(operation, data: data, progress: progress)
                } else {
                    try await environment.transport.upload(operation, data: data, progress: progress)
                }
            } catch {
                let timedOut = (error as? URLError)?.code == .timedOut
                throw ScreenshotPushFailure.part(offset + 1, count: operations.count, timedOut: timedOut, detail: Self.describe(error))
            }
            let sent = operation.offset + operation.length
            if data.isEmpty {
                items[index].status = .uploading(Double(offset + 1) / Double(operations.count))
            } else {
                noteSent(index, bytes: sent, of: data.count)
            }
        }
    }

    /// `bytes` of the image's `total` went out: the percentage moves on
    /// while it's uploading, never back.
    func noteSent(_ index: Int, bytes: Int, of total: Int) {
        guard items.indices.contains(index), case let .uploading(fraction) = items[index].status, total > 0 else { return }
        let sent = min(1, Double(bytes) / Double(total))
        if sent > fraction { items[index].status = .uploading(sent) }
    }

    /// Deletes a reservation that won't be committed, so the set doesn't
    /// keep an empty screenshot.
    func dropReservation(_ index: Int) async {
        guard let id = items[index].screenshotID, !items[index].isCommitted else { return }
        let groupID = items[index].groupID
        if await (try? send(ScreenshotUploadRequests.delete(screenshotID: id))) != nil {
            sets[groupID]?.order.removeAll { $0 == id }
        }
        items[index].screenshotID = nil
    }
}
