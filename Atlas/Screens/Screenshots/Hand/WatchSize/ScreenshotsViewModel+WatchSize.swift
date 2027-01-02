//
//  ScreenshotsViewModel+WatchSize.swift
//  Atlas
//

import Foundation

// Changing the Apple Watch size (README-DS §33): it's one for the app, so
// the new size's captures are imported for every language, and until the push
// the old one can be kept.
extension ScreenshotsViewModel {
    /// Apple Watch's sizes, in the sheet's order.
    var watchSizes: [PixelSize] { DeviceSpec.Device.watch.spec.acceptedSizes }

    /// The size the app's Apple Watch screenshots have; nil without any.
    var watchSizeInUse: PixelSize? {
        WatchSizeRule.sizeInUse(pageLocales.flatMap { watchSizesByLanguage[$0.code] ?? [] })
    }

    /// Sizes opens the Apple Watch sheet instead of the popover, while its
    /// screenshots can change.
    func opensSizeSheet(_ device: DeviceSpec.Device) -> Bool {
        device.spec.sameSizeInEveryLanguage && canEditShots
    }

    var watchSizeNeed: WatchSizeNeed {
        WatchSizeNeed(shares: pageLocales.compactMap { locale in
            let count = ownCount(locale: locale.code, displayType: .watch)
            return count == 0 ? nil : ScreenshotSizeSwap.Share(locale: locale, count: count)
        })
    }

    /// Import Captures…: the importer takes only `size` for Apple Watch, in
    /// place of what every language has.
    func importWatchCaptures(at size: PixelSize) {
        watchSizeToImport = size
        handSheet = .importFolder
    }

    /// A new size waiting to be pushed; nil while the files added by hand
    /// have the size that's live.
    var watchSizeChange: WatchSizeChange? {
        guard canEditShots, !restoredShots.isRestoring(on: .watch) else { return nil }
        let items = pageLocales.map { locale in
            (locale: locale, cells: handPageItems(locale: locale.code, displayType: .watch).filter { !$0.isDeleted }.map(\.cell))
        }
        let files = items.flatMap(\.cells).compactMap { cell -> PixelSize? in
            if case let .hand(file) = cell.image { file.pixelSize } else { nil }
        }
        let old = live.screenshotSets.filter { $0.displayType == .watch }.flatMap(\.screenshots).compactMap(\.pixelSize)
        guard let newSize = WatchSizeRule.sizeInUse(files), let oldSize = WatchSizeRule.sizeInUse(old.filter { $0 != newSize }) else { return nil }
        return WatchSizeChange(
            newSize: newSize, oldSize: oldSize,
            languagesLeft: items.filter { $0.cells.contains { handPixelSize(of: $0).map { $0 != newSize } ?? false } }.map(\.locale)
        )
    }

    /// `cells` without the deleted ones of another size than the one that
    /// stays. One deleted by hand in the same size keeps its place, with Undo.
    func withoutOldWatchSize(_ cells: [ScreenshotCell], on display: ScreenshotDisplayType) -> [ScreenshotCell] {
        guard display == .watch else { return cells }
        let staying = cells.filter { $0.state != .willBeDeleted }
        guard let size = WatchSizeRule.sizeInUse(staying.compactMap { handPixelSize(of: $0) }) else { return cells }
        return cells.filter { $0.state != .willBeDeleted || (handPixelSize(of: $0) ?? size) == size }
    }

    /// Keep the Old Size: every language's Apple Watch screenshots are what
    /// they were before the new ones, with Undo.
    func keepOldWatchSize() async {
        guard var document, let change = watchSizeChange else { return }
        let before = document
        for locale in pageLocales {
            document.keepOldWatchSize(locale: locale.code, insteadOf: change.newSize, live: live)
        }
        await commitHand(document, before: before, toast: String(
            localized: "Kept \(DeviceSpec.pixelsTitle(change.oldSize)). The new screenshots won’t be pushed.",
            comment: "kind:toast · Keep the Old Size"
        ))
    }
}
