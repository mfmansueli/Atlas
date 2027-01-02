//
//  WatchSizeChangeFixtures.swift
//  AtlasTests
//

#if DEBUG
import Foundation
@testable import Atlas

/// German's Apple Watch screenshots, live at one size and changed by hand to
/// another.
@MainActor
enum WatchSizeChangeFixtures {
    private typealias Fixtures = ScreenshotPushTestFixtures
    typealias Files = ScreenshotHandTestFiles

    static let ultra = PixelSize(width: 422, height: 514)
    static let series7 = PixelSize(width: 396, height: 484)

    /// A live set: `APP_WATCH_SERIES_7-0`…, or `checksums`' files.
    static func liveSet(_ type: WatchScreenshotType, locale: String = "de-DE", count: Int = 3, checksums: [String]? = nil) -> LiveScreenshotSet {
        LiveScreenshotSet(
            id: "set-\(type.rawValue)", locale: locale, displayType: .watch,
            screenshots: (0..<(checksums?.count ?? count)).map {
                LiveScreenshot(
                    id: "\(type.rawValue)-\($0)", fileName: "w\($0).png", checksum: checksums?[$0] ?? "\(type.rawValue)-sum-\($0)",
                    pixelSize: type.sizes.first
                )
            },
            watchType: type
        )
    }

    static func live(_ sets: LiveScreenshotSet...) -> LiveScreenshots {
        LiveScreenshots(screenshotSets: sets)
    }

    /// German's set as it starts from `start`, after `change`.
    static func document(start: LiveScreenshots, _ change: (inout ScreenshotHandSet) -> Void) -> ScreenshotsDocument {
        var document = ScreenshotsSampleDocuments.standard
        var set = document.handSetOrStart(locale: "de-DE", displayType: .watch, live: start)
        change(&set)
        document.setHandSet(set, locale: "de-DE", displayType: .watch)
        return document
    }

    /// The Series 7 set deleted and two Ultra files in its place.
    static func everythingDeleted() -> ScreenshotsDocument {
        document(start: live(liveSet(.series7))) { set in
            set.deleteAll()
            set.add([Files.file("a", size: ultra), Files.file("b", size: ultra)])
        }
    }

    /// The plan with only German's Apple Watch sets.
    static func plan(_ document: ScreenshotsDocument, live: LiveScreenshots, state: ScreenshotPushState = ScreenshotPushState()) -> ScreenshotPushPlan {
        var plan = ScreenshotPushPlanner().plan(Fixtures.input(document: document, live: live, state: state))
        plan.groups = plan.groups.filter { $0.displayType == .watch && $0.locale.code == "de-DE" }
        return plan
    }

    /// What German's page shows on Apple Watch.
    static func page(_ document: ScreenshotsDocument, live: LiveScreenshots) -> [ScreenshotCell] {
        ScreenshotMatrixBuilder().build(Fixtures.input(document: document, live: live).snapshot).pageRow(locale: "de-DE", displayType: .watch)
    }

    /// German's Series 7 screenshots, kept by an earlier push.
    static func backup(count: Int = 3) -> ScreenshotBackup {
        let images = (0..<count).map {
            ScreenshotBackupImage(
                backupID: "before", locale: "de-DE", displayType: .watch, position: $0, liveID: "APP_WATCH_SERIES_7-\($0)", fileName: "w\($0).png",
                checksum: "APP_WATCH_SERIES_7-sum-\($0)", pixelSize: series7, origin: .uploadedByHand, watchType: .series7
            )
        }
        return ScreenshotBackup(id: "before", appID: Fixtures.app.id, date: ScreenshotsSampleData.liveDate, images: images)
    }

    /// Whether a push's last commit comes before its first delete of a
    /// screenshot that was live. Taking out a failed upload of its own
    /// (`shot-6`) isn't one.
    static func uploadsGoFirst(_ log: [String]) -> Bool {
        guard let commit = log.lastIndex(where: { $0.hasPrefix("commit") }),
              let delete = log.firstIndex(where: { $0.hasPrefix("delete") && !$0.hasPrefix("delete shot-") })
        else { return false }
        return commit < delete
    }
}
#endif
