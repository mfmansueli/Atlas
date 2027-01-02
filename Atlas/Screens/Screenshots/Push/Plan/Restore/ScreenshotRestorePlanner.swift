//
//  ScreenshotRestorePlanner.swift
//  Atlas
//

import Foundation

/// A restore's kept screenshots, set by set: each goes back where it was, in
/// place of what Atlas put there since. The rest of the set stays: what that
/// push didn't touch, what this restore already put back, and what was added
/// outside Atlas. Pure.
struct ScreenshotRestorePlanner {
    let input: ScreenshotPlanInput
    let request: ScreenshotRestoreRequest
    let locale: StoreLocale

    struct Result {
        /// Nil when nothing has to go back.
        var group: ScreenshotPlanGroup?
        /// The kept screenshots the person left out of the restore.
        var kept: [ScreenshotPlanItem] = []
    }

    /// What's live in one set, by what the restore does with it.
    private struct Sorted {
        /// Kept screenshots that aren't live any more, in set order.
        var missing: [ScreenshotBackupImage]
        /// Put there by Atlas since.
        var added: [LiveScreenshot]
        var staying: [LiveScreenshot]
    }

    /// One set's `images`, on `watchType`'s size for Apple Watch.
    func plan(_ images: [ScreenshotBackupImage], watchType: WatchScreenshotType?) -> Result {
        guard let display = images.first?.displayType,
              let localizationID = input.context.localizationID(for: locale, displayType: display) else { return Result() }
        let liveSet = input.live.set(locale: locale.code, displayType: display, watchType: watchType)
        let live = liveSet?.screenshots ?? []
        let sorted = sort(live, images: images.sorted(by: ScreenshotBackupImage.isBefore))
        var left = sorted.added
        let old = replaced(by: sorted.missing, live: live, left: &left)

        var result = Result()
        var items: [ScreenshotPlanItem] = []
        var places: [[ScreenshotHandTarget]] = sorted.staying.map { [.keep(liveID: $0.id)] }
        for image in sorted.missing {
            let old = old[image.id]
            let item = ScreenshotPlanItem(
                appID: input.appID, cell: image.cell, slotName: input.document.slotName(image.position, on: display),
                content: .restore(image), old: old,
                oldOrigin: old.map { ScreenshotHandPlanner.origin(of: $0, document: input.document, locale: locale.code, display: display) }
                    ?? .uploadedByHand,
                source: .restore, watchType: watchType
            )
            let stays = old.map { [ScreenshotHandTarget.keep(liveID: $0.id)] } ?? []
            if isLeftOut(image) {
                result.kept.append(item)
                places.insert(stays, at: min(image.position, places.count))
            } else {
                items.append(item)
                // The old one keeps its place beside it until it's deleted.
                places.insert([.upload(itemID: item.id)] + stays, at: min(image.position, places.count))
            }
        }
        guard !items.isEmpty else { return result }
        result.group = ScreenshotPlanGroup(
            appID: input.appID, locale: locale, displayType: display, watchType: watchType, localizationID: localizationID,
            liveSet: liveSet, emptySetID: input.live.emptySet(locale: locale.code, displayType: display, watchType: watchType)?.id,
            items: items, extraLive: left, restoredOrder: places.flatMap(\.self), restoredFrom: request.backupDate,
            previews: input.live.previews(locale: locale.code, displayType: display),
            hasOtherSize: !input.live.otherWatchSets(locale: locale.code, than: watchType).isEmpty
        )
        return result
    }

    private func isLeftOut(_ image: ScreenshotBackupImage) -> Bool {
        input.state.keptRestores.contains(image.id)
    }

    /// The live screenshot each missing one takes the place of: the one in
    /// its position when Atlas put it there since, else another Atlas added.
    /// `left` keeps the ones none replaces.
    private func replaced(
        by missing: [ScreenshotBackupImage], live: [LiveScreenshot], left: inout [LiveScreenshot]
    ) -> [ScreenshotBackupImage.ID: LiveScreenshot] {
        var old: [ScreenshotBackupImage.ID: LiveScreenshot] = [:]
        for image in missing where live.indices.contains(image.position) {
            guard let index = left.firstIndex(where: { $0.id == live[image.position].id }) else { continue }
            old[image.id] = left.remove(at: index)
        }
        for image in missing where old[image.id] == nil && !isLeftOut(image) && !left.isEmpty {
            old[image.id] = left.removeFirst()
        }
        return old
    }

    private func sort(_ live: [LiveScreenshot], images: [ScreenshotBackupImage]) -> Sorted {
        var rest = live
        func take(liveID: String, checksum: String?) -> Bool {
            let index = rest.firstIndex { $0.id == liveID } ?? checksum.flatMap { sum in rest.firstIndex { $0.checksum == sum } }
            guard let index else { return false }
            rest.remove(at: index)
            return true
        }
        let imageIDs = Set(images.map(\.liveID))
        let before = images.lazy.compactMap(\.setBefore).first
        // The same file can be in a set twice: the ones the push left alone
        // are found first.
        for neighbor in before ?? [] where !imageIDs.contains(neighbor.liveID) {
            _ = take(liveID: neighbor.liveID, checksum: neighbor.checksum)
        }
        let missing = images.filter { !take(liveID: $0.liveID, checksum: $0.checksum) }
        let added = Set(rest.filter { isAdded($0, display: images[0].displayType, knowsBefore: before != nil) }.map(\.id))
        return Sorted(missing: missing, added: live.filter { added.contains($0.id) }, staying: live.filter { !added.contains($0.id) })
    }

    /// Whether Atlas put `shot` there since the kept ones left. A backup that
    /// doesn't say what was beside them goes by the day its render was
    /// pushed; a file added by hand stays then.
    private func isAdded(_ shot: LiveScreenshot, display: ScreenshotDisplayType, knowsBefore: Bool) -> Bool {
        if knowsBefore { return input.document.isFromAtlas(shot, locale: locale.code, displayType: display) }
        return input.document.pushed.contains {
            $0.cell.locale == locale.code && $0.cell.displayType == display && $0.checksum == shot.checksum && $0.date >= request.backupDate
        }
    }
}
