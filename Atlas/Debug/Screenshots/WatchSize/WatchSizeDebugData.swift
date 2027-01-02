//
//  WatchSizeDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Lumen Journal's watch app in three languages, five screenshots each, at
/// the old size (396 × 484) and the new one (422 × 514), and the push of
/// December 28 at 14:32 that changed one for the other.
@MainActor
struct WatchSizeDebugData {
    static let locales = ["en-US", "de-DE", "ja"]
    static let oldSize = PixelSize(width: 396, height: 484)
    static let newSize = PixelSize(width: 422, height: 514)
    static let count = 5
    static let appID = DebugFixtures.AppID.lumen
    static let recordID = UUID(uuidString: "5C2EE4C0-1228-4000-8000-000000001432") ?? UUID()

    static var pushDate: Date {
        DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 12, day: 28, hour: 14, minute: 32).date ?? .distantPast
    }

    static var backupID: String { ScreenshotBackup.id(for: pushDate) }

    /// What people see on the App Store page.
    let live: LiveScreenshots
    /// Each live screenshot's file.
    private(set) var liveFiles: [LiveScreenshot.ID: Data] = [:]
    /// The old set, kept when the push replaced it; empty before it.
    let backups = InMemoryScreenshotBackupStore()
    /// The app's document, with the new size's files added by hand.
    private(set) var document = ScreenshotsDocument.empty(primary: "en-US")

    /// `isPushed`: the new size is on the App Store page and the old one is
    /// kept on this Mac. Otherwise the old size is, and `addsNewSize` has the
    /// new one waiting to be pushed.
    init(isPushed: Bool, addsNewSize: Bool = true) {
        let size = isPushed ? Self.newSize : Self.oldSize
        var sets: [LiveScreenshotSet] = []
        var files: [LiveScreenshot.ID: Data] = [:]
        for locale in Self.locales {
            let shots = (0..<Self.count).map { slot in
                let data = WatchSizeDebugImages.png(locale: locale, slot: slot, size: size)
                let shot = LiveScreenshot(
                    id: "watch-size|\(locale)|\(slot)", fileName: Self.fileName(slot), checksum: ScreenshotPNG.checksum(data), pixelSize: size
                )
                files[shot.id] = data
                return shot
            }
            sets.append(LiveScreenshotSet(
                id: "watch-size|\(locale)", locale: locale, displayType: .watch, screenshots: shots, watchType: WatchScreenshotType(size: size)
            ))
        }
        live = LiveScreenshots(screenshotSets: sets)
        liveFiles = files
        document.scope.setLocalized(Self.locales)
        if isPushed { keepOldSet() }
        guard isPushed || addsNewSize else { return }
        for locale in Self.locales {
            var set = isPushed
                ? ScreenshotHandSet.starting(locale: locale, displayType: .watch, bases: [])
                : document.handSetOrStart(locale: locale, displayType: .watch, live: live)
            set.deleteAll()
            set.add((0..<Self.count).compactMap { Self.file(locale: locale, slot: $0) })
            document.setHandSet(set, locale: locale, displayType: .watch)
        }
    }

    /// Edits nobody pushed yet: a new order in English (U.S.) and a replaced
    /// screenshot in German.
    mutating func change() {
        if var english = document.handSet(locale: "en-US", displayType: .watch), english.slots.count > 1 {
            english.swap(english.slots[0].id, english.slots[1].id)
            document.setHandSet(english, locale: "en-US", displayType: .watch)
        }
        // The Japanese screen stands in for a new capture.
        if var german = document.handSet(locale: "de-DE", displayType: .watch), let file = Self.file(locale: "ja", slot: 1) {
            german.replace(position: 1, with: file)
            document.setHandSet(german, locale: "de-DE", displayType: .watch)
        }
    }

    /// The old set of every language, queued to go back.
    var restoring: ScreenshotPushState {
        guard let backup = backups.backup(id: Self.backupID, appID: Self.appID) else { return ScreenshotPushState() }
        let input = ScreenshotPlanInput(appID: Self.appID, appName: "Lumen Journal", document: document, live: live, context: Self.context)
        let draft = ScreenshotRestoreDrafter(backup: backup, localeCodes: Self.locales, input: input, plan: nil).draft()
        return ScreenshotPushState(restores: draft.requests)
    }

    /// Activity's row: 15 images in 3 languages.
    static var record: PushRecord {
        let summary = ScreenshotPushSummary(
            pushedCount: locales.count * count, failures: [], locales: locales, keptLocales: locales, backupID: backupID, isRestore: false
        )
        return PushRecord(
            id: recordID, date: pushDate, appID: appID, appName: "Lumen Journal", title: summary.title, pushed: [], screenshots: summary
        )
    }

    private static var context: ScreenshotsContext {
        let pages = locales.compactMap { code in StoreLocaleCatalog.locale(code: code).map { ($0, "debug-loc-\(code)") } }
        return ScreenshotsContext(
            primaryLocale: .englishUS,
            version: ScreenshotsVersion(id: "debug", versionString: "1.4", stateTitle: "Prepare for Submission", isEditable: true),
            localizations: Dictionary(pages) { first, _ in first }
        )
    }

    private func keepOldSet() {
        for locale in Self.locales {
            for slot in 0..<Self.count {
                let data = WatchSizeDebugImages.png(locale: locale, slot: slot, size: Self.oldSize)
                let image = ScreenshotBackupImage(
                    backupID: Self.backupID, locale: locale, displayType: .watch, position: slot, liveID: "kept|\(locale)|\(slot)",
                    fileName: Self.fileName(slot), checksum: ScreenshotPNG.checksum(data), pixelSize: Self.oldSize, origin: .uploadedByHand,
                    watchType: .series7
                )
                try? backups.keep(data, as: image, appID: Self.appID, date: Self.pushDate)
            }
        }
    }

    private static func file(locale: String, slot: Int) -> ScreenshotHandFile? {
        try? ScreenshotHandFilesFolder.shared.save(
            WatchSizeDebugImages.png(locale: locale, slot: slot, size: newSize), fileName: fileName(slot), pixelSize: newSize, appID: appID
        )
    }

    private static func fileName(_ slot: Int) -> String { "Watch-\(slot + 1).png" }
}
#endif
