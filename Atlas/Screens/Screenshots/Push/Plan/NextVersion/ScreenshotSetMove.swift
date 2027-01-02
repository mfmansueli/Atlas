//
//  ScreenshotSetMove.swift
//  Atlas
//

import Foundation

/// A set planned on the version on the App Store, found again in the next
/// one. App Store Connect copies the old version's screenshots into a new
/// one, under other IDs: the same places are replaced, kept, deleted and
/// put in order there, and the version people see keeps its own. Pure.
enum ScreenshotSetMove {
    /// What the next version has: its localizations' IDs and its sets.
    struct Target: Hashable, Sendable {
        var localizations: [StoreLocale: String]
        var live: LiveScreenshots
    }

    /// `group` with the new version's IDs, or nil when its set isn't the
    /// one that was planned: App Store Connect hasn't copied all of it yet,
    /// or someone changed it there.
    static func moved(_ group: ScreenshotPlanGroup, to target: Target) -> ScreenshotPlanGroup? {
        guard let localizationID = target.localizations[group.locale] else { return nil }
        let planned = group.liveSet?.screenshots ?? []
        let set = target.live.set(locale: group.locale.code, displayType: group.displayType, watchType: group.watchType)
        let copies = set?.screenshots ?? []
        guard planned.count == copies.count, zip(planned, copies).allSatisfy(isSame) else { return nil }
        let new = Dictionary(zip(planned, copies).map { ($0.id, copy($1, of: $0)) }) { first, _ in first }
        var moved = group
        moved.localizationID = localizationID
        moved.liveSet = set.map { set in
            var set = set
            set.screenshots = planned.compactMap { new[$0.id] }
            return set
        }
        moved.emptySetID = target.live.emptySet(locale: group.locale.code, displayType: group.displayType, watchType: group.watchType)?.id
        moved.previews = target.live.previews(locale: group.locale.code, displayType: group.displayType)
        moved.extraLive = group.extraLive.compactMap { new[$0.id] }
        func follow(_ place: ScreenshotHandTarget) -> ScreenshotHandTarget {
            guard case let .keep(liveID) = place, let shot = new[liveID] else { return place }
            return .keep(liveID: shot.id)
        }
        moved.arrangement = group.arrangement?.map(follow)
        moved.restoredOrder = group.restoredOrder?.map(follow)
        moved.items = group.items.map { item in
            var item = item
            item.old = item.old.flatMap { new[$0.id] }
            item.handOrder = item.handOrder.map { new[$0]?.id ?? $0 }
            return item
        }
        moved.waitsForVersion = false
        return moved
    }

    /// The same file in the same place: its checksum when App Store Connect
    /// gives both, else its name.
    private static func isSame(_ planned: LiveScreenshot, _ copy: LiveScreenshot) -> Bool {
        if let lhs = planned.checksum, let rhs = copy.checksum { return lhs == rhs }
        return planned.fileName.isEmpty || copy.fileName.isEmpty || planned.fileName == copy.fileName
    }

    /// The copy, with the old one's image while Apple is still making its
    /// own: they're the same file, and it's kept on this Mac before the
    /// copy is deleted.
    private static func copy(_ copy: LiveScreenshot, of planned: LiveScreenshot) -> LiveScreenshot {
        guard copy.missingImage != nil else { return copy }
        var copy = copy
        copy.pixelSize = planned.pixelSize
        copy.imageURLTemplate = planned.imageURLTemplate
        copy.deliveryState = planned.deliveryState
        return copy
    }
}
