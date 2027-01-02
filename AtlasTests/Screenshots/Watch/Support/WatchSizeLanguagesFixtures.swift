//
//  WatchSizeLanguagesFixtures.swift
//  AtlasTests
//

#if DEBUG
import Foundation
@testable import Atlas

/// English (U.S.), German and Japanese's Apple Watch screenshots, two each,
/// changing from 396 × 484 to 422 × 514: nothing else is in the app.
@MainActor
enum WatchSizeLanguagesFixtures {
    private typealias Push = ScreenshotPushTestFixtures
    private typealias Files = ScreenshotHandTestFiles

    static let locales = ["en-US", "de-DE", "ja"]
    static let oldSize = PixelSize(width: 396, height: 484)
    static let newSize = PixelSize(width: 422, height: 514)
    static let pushDate = DateComponents(
        calendar: Calendar(identifier: .gregorian), year: 2026, month: 12, day: 28, hour: 14, minute: 32
    ).date ?? .distantPast

    // MARK: - Before the push

    /// The old size live in every language: `old-de-DE-0`, `old-de-DE-1`.
    static var oldLive: LiveScreenshots {
        LiveScreenshots(screenshotSets: locales.map { locale in
            set(.series7, locale: locale, shots: (0..<2).map { shot("old-\(locale)-\($0)", size: oldSize) })
        })
    }

    /// Every language's set replaced by two files of the new size:
    /// `de-DE-a`, `de-DE-b`.
    static func changed(in codes: [String] = locales) -> ScreenshotsDocument {
        var document = empty
        for locale in codes {
            var set = document.handSetOrStart(locale: locale, displayType: .watch, live: oldLive)
            set.deleteAll()
            set.add(files(locale))
            document.setHandSet(set, locale: locale, displayType: .watch)
        }
        return document
    }

    // MARK: - After it

    /// The new size live in every language, from those files.
    static var newLive: LiveScreenshots {
        LiveScreenshots(screenshotSets: locales.map { locale in
            set(.ultra, locale: locale, shots: files(locale).map { shot("new-\($0.id)", checksum: $0.checksum, size: newSize) })
        })
    }

    /// What the push left: each language's files, and no edit waiting.
    static var pushed: ScreenshotsDocument {
        var document = empty
        for locale in locales {
            var set = ScreenshotHandSet.starting(locale: locale, displayType: .watch, bases: [])
            set.add(files(locale))
            document.setHandSet(set, locale: locale, displayType: .watch)
        }
        return document
    }

    /// The old size, kept by that push.
    static func backup(of codes: [String] = locales) -> ScreenshotBackup {
        let id = ScreenshotBackup.id(for: pushDate)
        let images = codes.flatMap { locale in
            (0..<2).map {
                ScreenshotBackupImage(
                    backupID: id, locale: locale, displayType: .watch, position: $0, liveID: "old-\(locale)-\($0)", fileName: "old-\($0).png",
                    checksum: "sum-old-\(locale)-\($0)", pixelSize: oldSize, origin: .uploadedByHand, watchType: .series7
                )
            }
        }
        return ScreenshotBackup(id: id, appID: Push.app.id, date: pushDate, images: images)
    }

    // MARK: - Plans

    static func input(_ document: ScreenshotsDocument, live: LiveScreenshots, state: ScreenshotPushState = ScreenshotPushState()) -> ScreenshotPlanInput {
        Push.input(document: document, live: live, state: state)
    }

    static func plan(_ document: ScreenshotsDocument, live: LiveScreenshots, state: ScreenshotPushState = ScreenshotPushState()) -> ScreenshotPushPlan {
        ScreenshotPushPlanner().plan(input(document, live: live, state: state))
    }

    static func draft(
        _ document: ScreenshotsDocument = pushed,
        live: LiveScreenshots = newLive,
        backup: ScreenshotBackup = backup(),
        codes: [String] = locales
    ) -> ScreenshotRestoreDraft {
        ScreenshotRestoreDrafter(backup: backup, localeCodes: codes, input: input(document, live: live), plan: plan(document, live: live)).draft()
    }

    static func files(_ locale: String) -> [ScreenshotHandFile] {
        [Files.file("\(locale)-a", size: newSize), Files.file("\(locale)-b", size: newSize)]
    }

    private static var empty: ScreenshotsDocument {
        var document = ScreenshotsDocument.empty(primary: "en-US")
        document.scope.setLocalized(locales)
        return document
    }

    private static func set(_ type: WatchScreenshotType, locale: String, shots: [LiveScreenshot]) -> LiveScreenshotSet {
        LiveScreenshotSet(id: "set-\(type.rawValue)-\(locale)", locale: locale, displayType: .watch, screenshots: shots, watchType: type)
    }

    private static func shot(_ id: String, checksum: String? = nil, size: PixelSize) -> LiveScreenshot {
        LiveScreenshot(id: id, fileName: "\(id).png", checksum: checksum ?? "sum-\(id)", pixelSize: size)
    }
}
#endif
