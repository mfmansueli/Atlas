//
//  MCPWatchSizes.swift
//  Atlas
//

import Foundation

/// The Apple Watch screenshot sizes an app's languages use, as
/// `propose_screenshot_file` checks a file against them (board 94's rule:
/// one size in every language, `WatchSizeRule`). Each language's set is
/// taken as the person left it, or as it starts from what's live; deleted
/// screenshots and the one being replaced don't count.
enum MCPWatchSizes {
    /// The sizes in use around `locale`'s set; `replacing` is the kept
    /// position (from 0) the new file takes, nil when it's added.
    static func inUse(
        document: ScreenshotsDocument, live: LiveScreenshots, locale: String, replacing position: Int?
    ) -> WatchSizeRule.InUse {
        var locales = Set((document.handSets ?? []).filter { $0.displayType == .watch }.map(\.locale))
        locales.formUnion(live.screenshotSets.filter { $0.displayType == .watch && !$0.screenshots.isEmpty }.map(\.locale))
        var inUse = WatchSizeRule.InUse()
        for code in locales.sorted() {
            let set = document.handSetOrStart(locale: code, displayType: .watch, live: live)
            var kept = set.kept
            if code == locale, let position, kept.indices.contains(position) {
                kept.remove(at: position)
            }
            let sizes = kept.compactMap { size(of: $0, locale: code, live: live) }
            if code == locale {
                inUse.thisLanguage += sizes
            } else {
                inUse.otherLanguages += sizes
            }
        }
        return inUse
    }

    /// A slot's size: its file's, else the live screenshot it stands for.
    private static func size(of slot: ScreenshotHandSlot, locale: String, live: LiveScreenshots) -> PixelSize? {
        if let file = slot.file { return file.pixelSize }
        guard case let .live(id, _, _) = slot.base else { return nil }
        // In whichever of Apple Watch's sets it is.
        return live.screenshotSets.lazy.filter { $0.locale == locale && $0.displayType == .watch }.flatMap(\.screenshots).first { $0.id == id }?.pixelSize
    }
}
