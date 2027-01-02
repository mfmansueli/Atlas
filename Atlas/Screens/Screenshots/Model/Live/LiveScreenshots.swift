//
//  LiveScreenshots.swift
//  Atlas
//

import Foundation

/// What the version shows in App Store Connect right now: screenshot sets
/// and App Preview sets per locale and display type.
struct LiveScreenshots: Codable, Hashable, Sendable {
    var screenshotSets: [LiveScreenshotSet]
    var previewSets: [LiveAppPreviewSet]

    init(screenshotSets: [LiveScreenshotSet] = [], previewSets: [LiveAppPreviewSet] = []) {
        self.screenshotSets = screenshotSets
        self.previewSets = previewSets
    }

    /// Shows `sets`, from the App Asset Library, in place of the old type's
    /// for the same language and device: a page never lists both.
    mutating func useLibrarySets(_ sets: [LiveScreenshotSet]) {
        for set in sets {
            screenshotSets.removeAll { $0.locale == set.locale && $0.displayType == set.displayType }
            screenshotSets.append(set)
        }
    }

    /// `locale`'s set on a device. Apple Watch has a set per size: the one
    /// of `watchType`, or without it the size most languages use, when a
    /// language has several.
    func set(locale: String, displayType: ScreenshotDisplayType, watchType: WatchScreenshotType? = nil) -> LiveScreenshotSet? {
        guard displayType == .watch else {
            return screenshotSets.first { $0.locale == locale && $0.displayType == displayType && !$0.screenshots.isEmpty }
        }
        let sets = screenshotSets.filter { $0.locale == locale && $0.displayType == .watch && !$0.screenshots.isEmpty }
        if let watchType { return sets.first { $0.watchSetType == watchType } }
        guard sets.count > 1 else { return sets.first }
        return sets.min { watchRank($0) < watchRank($1) }
    }

    /// `locale`'s Apple Watch sets of other sizes than `watchType`, without
    /// the empty ones. None without a size, as on other devices.
    func otherWatchSets(locale: String, than watchType: WatchScreenshotType?) -> [LiveScreenshotSet] {
        guard let watchType else { return [] }
        return screenshotSets.filter { set in
            set.locale == locale && set.displayType == .watch && !set.screenshots.isEmpty && set.watchSetType != watchType
        }
    }

    /// 0 for a set of the Apple Watch size most languages have, then the
    /// others from the newest watches' down.
    private func watchRank(_ set: LiveScreenshotSet) -> Int {
        let types = WatchScreenshotType.allCases
        let counts = types.map { type in screenshotSets.count { $0.watchSetType == type && !$0.screenshots.isEmpty } }
        let rank = set.watchSetType.flatMap(types.firstIndex(of:)) ?? types.count
        return rank == counts.firstIndex(of: counts.max() ?? 0) ? 0 : rank + 1
    }

    /// A set App Store Connect has here with nothing in it, left by an
    /// upload that never finished. It shows nothing, but creating another
    /// is refused ("Screenshot Set Already Exists"), so a push fills it. On
    /// Apple Watch, only one of `watchType`'s size does.
    func emptySet(locale: String, displayType: ScreenshotDisplayType, watchType: WatchScreenshotType? = nil) -> LiveScreenshotSet? {
        screenshotSets.first { set in
            set.locale == locale && set.displayType == displayType && set.screenshots.isEmpty
                && (watchType == nil || set.watchSetType == watchType)
        }
    }

    func screenshot(locale: String, displayType: ScreenshotDisplayType, slot: Int) -> LiveScreenshot? {
        set(locale: locale, displayType: displayType)?.screenshot(slot: slot)
    }

    func previews(locale: String, displayType: ScreenshotDisplayType) -> LiveAppPreviewSet? {
        previewSets.first { $0.locale == locale && $0.displayType == displayType && $0.previewCount > 0 }
    }

    /// Whether any language has screenshots on `displayType`.
    func hasScreenshots(on displayType: ScreenshotDisplayType) -> Bool {
        screenshotSets.contains { $0.displayType == displayType && !$0.screenshots.isEmpty }
    }

    /// Whether `locale` has a screenshot set of its own on any display type.
    func hasOwnSet(locale: String) -> Bool {
        screenshotSets.contains { $0.locale == locale && !$0.screenshots.isEmpty }
    }
}
