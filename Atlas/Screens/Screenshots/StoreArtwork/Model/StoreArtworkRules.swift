//
//  StoreArtworkRules.swift
//  Atlas
//

import Foundation

/// Board 78's rule for the Screenshots page: screenshots 1–3 on iPhone are
/// marked "In search" (what search shows without artwork).
enum StoreArtworkRules {
    /// How many screenshots search results show on iPhone.
    static let searchShotCount = 3

    /// Whether the screenshot `keptIndex` places in (deleted ones not
    /// counted) shows in search results: the first three, on iPhone.
    static func marksInSearch(keptIndex: Int?, display: ScreenshotDisplayType) -> Bool {
        guard let keptIndex, display == .iPhone else { return false }
        return keptIndex < searchShotCount
    }
}
