//
//  ScreenshotsStripLanguage.swift
//  Atlas
//

import Foundation

/// What a language's card in Screenshots' strip counts: the captions
/// suggested in it, its screenshots not pushed yet on the device in view,
/// and whether it has none of its own there.
struct ScreenshotsStripLanguage: Hashable, Sendable {
    let locale: StoreLocale
    var suggested = 0
    var notPushed = 0
    /// No screenshots of its own on the device in view: the App Store shows
    /// the primary language's.
    var usesPrimary = false
    /// Where its screenshots are when nothing of it waits for a push.
    var place = ScreenshotsPlace.onAppStore
}
