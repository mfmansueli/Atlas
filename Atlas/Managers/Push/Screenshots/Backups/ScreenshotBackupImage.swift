//
//  ScreenshotBackupImage.swift
//  Atlas
//

import Foundation

/// One live screenshot a push replaced, kept on this Mac before it was
/// deleted: where it was (locale, display type, position in the set),
/// what App Store Connect called it, and how it had been made.
struct ScreenshotBackupImage: Codable, Hashable, Sendable, Identifiable {
    /// A screenshot of the set it was in.
    struct Neighbor: Codable, Hashable, Sendable {
        var liveID: String
        var checksum: String?

        init(_ shot: LiveScreenshot) {
            liveID = shot.id
            checksum = shot.checksum
        }
    }

    /// The backup (one push) it belongs to.
    var backupID: String
    var locale: String
    var displayType: ScreenshotDisplayType
    /// Its position in the set when it was replaced, from 0.
    var position: Int
    /// The `appScreenshots` ID it had.
    var liveID: String
    var fileName: String
    var checksum: String?
    var pixelSize: PixelSize?
    var origin: ScreenshotBackupOrigin
    /// Which of Apple Watch's sets it was in; nil on other devices, and in
    /// backups from when Atlas read only the largest watch's.
    var watchType: WatchScreenshotType?
    /// Every screenshot its set had when the push began, this one too:
    /// Restore leaves the others alone. Nil in backups from before this was
    /// noted.
    var setBefore: [Neighbor]?

    var id: String { "\(backupID)|\(locale)|\(setName)|\(position)" }

    /// The set it goes back in on Apple Watch, where a push can replace
    /// screenshots of two sizes; nil on other devices.
    var watchSetType: WatchScreenshotType? {
        guard displayType == .watch else { return nil }
        return watchType ?? pixelSize.flatMap(WatchScreenshotType.init(size:)) ?? .ultra
    }

    private var setName: String { watchType?.rawValue ?? displayType.rawValue }

    /// Set order, one Apple Watch size's after the other's.
    static func isBefore(_ lhs: ScreenshotBackupImage, _ rhs: ScreenshotBackupImage) -> Bool {
        (lhs.watchSetType?.rawValue ?? "", lhs.position) < (rhs.watchSetType?.rawValue ?? "", rhs.position)
    }

    /// The slot a restore puts it back in.
    var cell: ScreenshotCellKey {
        ScreenshotCellKey(locale: locale, displayType: displayType, slot: position)
    }

    /// Where the file is inside the backup's folder:
    /// `de-DE/APP_IPHONE_67/3.png`.
    var relativePath: String {
        "\(locale)/\(setName)/\(position + 1).png"
    }
}
