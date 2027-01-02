//
//  ScreenshotsDocument+WatchSets.swift
//  Atlas
//

import Foundation

// Apple Watch has a set per size in App Store Connect (`WatchScreenshotType`).
// A language's screenshots are compared with, and go in, the set of their own
// size. A set of another size only loses what the person deleted or replaced
// when they changed the size by hand.
extension ScreenshotsDocument {
    /// The live set `locale`'s screenshots on a device go in; nil when the
    /// push makes it.
    func liveSet(locale: String, displayType: ScreenshotDisplayType, in live: LiveScreenshots) -> LiveScreenshotSet? {
        guard displayType == .watch else { return live.set(locale: locale, displayType: displayType) }
        return live.set(locale: locale, displayType: .watch, watchType: watchType(locale: locale, live: live))
    }

    /// `locale`'s live Apple Watch sets of other sizes than its screenshots
    /// have; none on other devices.
    func otherLiveSets(locale: String, displayType: ScreenshotDisplayType, in live: LiveScreenshots) -> [LiveScreenshotSet] {
        guard displayType == .watch else { return [] }
        return live.otherWatchSets(
            locale: locale, than: watchType(locale: locale, live: live) ?? live.set(locale: locale, displayType: .watch)?.watchSetType
        )
    }

    /// Whether `locale`'s live screenshot is a file the set changed by hand
    /// has or had, or a render Atlas pushed: not one that was put there
    /// outside Atlas.
    func isFromAtlas(_ shot: LiveScreenshot, locale: String, displayType: ScreenshotDisplayType) -> Bool {
        guard let checksum = shot.checksum else { return false }
        if let set = handSet(locale: locale, displayType: displayType),
           set.slots.contains(where: { $0.file?.checksum == checksum }) || set.removedFiles?.contains(checksum) == true { return true }
        return pushed.contains { $0.cell.locale == locale && $0.cell.displayType == displayType && $0.checksum == checksum }
    }

    /// Takes `newSize`'s files out of `locale`'s set: it's what was there
    /// before them. Ones a push already sent leave with the next push.
    mutating func keepOldWatchSize(locale: String, insteadOf newSize: PixelSize, live: LiveScreenshots) {
        guard let set = handSet(locale: locale, displayType: .watch), set.kept.contains(where: { $0.file?.pixelSize == newSize }) else { return }
        let files = Set(set.slots.compactMap { $0.file?.checksum } + (set.removedFiles ?? []))
        let sets = live.screenshotSets.filter { $0.locale == locale && $0.displayType == .watch && !$0.screenshots.isEmpty }
        let sent = sets.flatMap(\.screenshots).filter { shot in
            shot.pixelSize == newSize && shot.checksum.map(files.contains) == true
        }
        guard !sent.isEmpty, !rendersByTemplate(locale: locale, displayType: .watch) else {
            return setHandSet(nil, locale: locale, displayType: .watch)
        }
        let old = sets.first { $0.screenshots.contains { shot in !sent.contains { $0.id == shot.id } } } ?? sets.first
        var kept = ScreenshotHandSet.starting(
            locale: locale, displayType: .watch,
            bases: (old?.screenshots ?? []).map { .live(id: $0.id, fileName: $0.fileName, checksum: $0.checksum) }
        )
        for slot in kept.slots where sent.contains(where: { $0.id == slot.base?.liveID }) { kept.delete(slot.id) }
        kept.removedFiles = sent.compactMap(\.checksum)
        setHandSet(kept, locale: locale, displayType: .watch)
    }

    /// Which of Apple Watch's sets `locale`'s screenshots are: the one for
    /// the size of a file added by hand, else the one the set changed by hand
    /// started from, else the template's. Nil when only what's live says it.
    func watchType(locale: String, live: LiveScreenshots) -> WatchScreenshotType? {
        let hand = handSet(locale: locale, displayType: .watch)
        if let size = hand?.kept.lazy.compactMap({ $0.file?.pixelSize }).first, let type = WatchScreenshotType(size: size) { return type }
        let started = Set(hand?.slots.compactMap(\.base?.liveID) ?? [])
        if !started.isEmpty, let set = live.screenshotSets.first(where: { set in
            set.locale == locale && set.displayType == .watch && set.screenshots.contains { started.contains($0.id) }
        }) {
            return set.watchSetType
        }
        return rendersByTemplate(locale: locale, displayType: .watch) ? .rendered : nil
    }
}
