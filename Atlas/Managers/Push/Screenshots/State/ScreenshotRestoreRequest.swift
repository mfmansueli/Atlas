//
//  ScreenshotRestoreRequest.swift
//  Atlas
//

import Foundation

/// A locale's kept screenshots queued by Restore Previous Screenshots…:
/// they go back through Review & Push like any other images. The request
/// lasts until they're pushed, or until the locale goes back to the
/// template (Use Template Again unpins it). One for Apple Watch alone
/// (`onlyOn`) leaves the locale's other devices as they are.
struct ScreenshotRestoreRequest: Codable, Hashable, Sendable, Identifiable {
    var locale: String
    var backupID: String
    /// When the screenshots were kept: "Restore from Oct 12".
    var backupDate: Date
    var images: [ScreenshotBackupImage]
    /// The sizes of the Apple Watch screenshots it puts back: what Atlas put
    /// in the sets of other sizes since then leaves once they're there. Kept
    /// while `images` empties. Nil without any, and in older requests.
    var watchTypes: [WatchScreenshotType]?
    /// The only device it's about; nil for everything kept in the locale.
    /// Apple Watch's goes back in every language together, because its size
    /// is one for the app.
    var onlyOn: ScreenshotDisplayType?
    /// False when Atlas doesn't make the screenshots it puts back, so the
    /// locale isn't pinned and the template keeps its other devices up to
    /// date. Nil, as in requests saved before, is a pinned one.
    var pinsLocale: Bool?

    var id: String { [locale, backupID, onlyOn?.rawValue].compactMap(\.self).joined(separator: "|") }

    /// The devices whose screenshots wait for it.
    var displays: Set<ScreenshotDisplayType> {
        Set(images.map(\.displayType)).union(watchTypes == nil ? [] : [.watch])
    }

    func covers(_ display: ScreenshotDisplayType) -> Bool { displays.contains(display) }

    /// Whether it puts back something `other` does too.
    func overlaps(_ other: ScreenshotRestoreRequest) -> Bool {
        locale == other.locale && (id == other.id || !displays.isDisjoint(with: other.displays))
    }
}
