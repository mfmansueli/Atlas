//
//  ScreenshotRestoredRows.swift
//  Atlas
//

import Foundation

/// A language's screenshots as a queued restore leaves them, for the page:
/// the kept ones in their places, among what stays. Pure.
struct ScreenshotRestoredRows {
    /// The app's document with those sets in place of the restored ones.
    private(set) var document: ScreenshotsDocument
    /// The kept screenshot each stand-in file is.
    private(set) var images: [ScreenshotHandFile.ID: ScreenshotBackupImage] = [:]

    init(_ input: ScreenshotPlanInput) {
        document = input.document
        let groups = ScreenshotPushPlanner().restoring(input).groups.values
        for group in groups {
            // The set that takes this one's place is the one to show.
            if let replacement = group.replacement, groups.contains(where: { $0.id == replacement.groupID && $0.locale == group.locale }) { continue }
            let set = ScreenshotHandSet(locale: group.locale.code, displayType: group.displayType, slots: slots(of: group))
            document.setHandSet(set, locale: set.locale, displayType: set.displayType)
        }
    }

    private mutating func slots(of group: ScreenshotPlanGroup) -> [ScreenshotHandSlot] {
        let leaving = Set(group.items.compactMap(\.old?.id) + group.extraLive.map(\.id))
        let live = Dictionary((group.liveSet?.screenshots ?? []).map { ($0.id, $0) }) { first, _ in first }
        // Only what Atlas put there leaves, and nothing comes back.
        guard let order = group.restoredOrder else {
            return (group.liveSet?.screenshots ?? []).map {
                ScreenshotHandSlot(id: $0.id, base: Self.base($0), isDeleted: leaving.contains($0.id))
            }
        }
        let items = Dictionary(group.items.map { ($0.id, $0) }) { first, _ in first }
        return order.compactMap { target in
            switch target {
            case let .keep(id):
                guard !leaving.contains(id), let shot = live[id] else { return nil }
                return ScreenshotHandSlot(id: id, base: Self.base(shot))
            case let .upload(itemID):
                guard let image = items[itemID]?.content.backupImage else { return nil }
                let file = Self.file(for: image, from: group.restoredFrom)
                images[file.id] = image
                return ScreenshotHandSlot(id: image.id, base: nil, file: file)
            }
        }
    }

    private static func base(_ shot: LiveScreenshot) -> ScreenshotHandBase {
        .live(id: shot.id, fileName: shot.fileName, checksum: shot.checksum)
    }

    private static func file(for image: ScreenshotBackupImage, from date: Date?) -> ScreenshotHandFile {
        ScreenshotHandFile(
            id: "restore|\(image.id)", fileName: image.fileName, checksum: image.checksum ?? image.id,
            pixelSize: image.pixelSize ?? image.displayType.portraitPixelSize, byteCount: 0, addedAt: date ?? .distantPast
        )
    }
}
