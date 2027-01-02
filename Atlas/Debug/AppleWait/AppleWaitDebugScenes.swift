//
//  AppleWaitDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// A section waiting for Apple (README-DS §35, board 120), on Ratings &
/// Reviews of Lumen Journal (`-AtlasDebugScene <id>`). The waits are set,
/// not asked for: no scene sends a request.
///
/// - `wt-full`: never read, under the sentence; `wt-open`: its content
///   there, the sentence in the status line.
/// - `wt-long`: the key used up its hour, with what was read at 14:32;
///   `wt-long0`: the same before the first read; `wt-why`: Why This
///   Happens.
/// - `wt-around`: `wt-long` when Apple didn't say when, as it usually
///   doesn't; `wt-ok`: over.
enum AppleWaitDebugScenes {
    typealias Data = SampleReviewsData

    static let ids = ["wt-full", "wt-open", "wt-long", "wt-long0", "wt-why", "wt-around", "wt-ok"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "wt-full":
            AppleWaitDebugLaunch.refreshes = true
            return scene(short, isRead: false)
        case "wt-open":
            AppleWaitDebugLaunch.refreshes = true
            return scene(short)
        case "wt-long": return scene(long())
        case "wt-long0": return scene(long(), isRead: false)
        case "wt-why":
            AppleWaitDebugLaunch.explains = true
            return scene(long())
        case "wt-around": return scene(long(isEstimate: true))
        case "wt-ok": return scene(nil)
        default: return nil
        }
    }

    private static var short: AppleWait {
        AppleWait(from: time(15, 2), until: time(15, 3))
    }

    private static func long(isEstimate: Bool = false) -> AppleWait {
        AppleWait(from: time(15, 2), until: time(15, 10), isEstimate: isEstimate)
    }

    /// That time on the sample's day, on this Mac's clock.
    private static func time(_ hour: Int, _ minute: Int) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Data.today) ?? Data.today
    }

    @MainActor
    private static func scene(_ wait: AppleWait?, isRead: Bool = true) -> AnyView {
        let store: ReviewsStore
        if isRead {
            var archive = Data.archive
            archive.fetchedAt = time(14, 32)
            store = Data.store(archive: archive)
        } else {
            store = ReviewsStore()
        }
        store.now = { Data.today }
        var services = WorkspaceServices.debug
        services.reviews = SampleReviewsServices(neverFinishes: !isRead)
        // A Refresh that waits too, so its arrow turns.
        if AppleWaitDebugLaunch.refreshes { services.appList = RefreshDebugAppListServices(delay: .seconds(3600)) }
        services.waits = AppleWaitCenter(visible: wait.map { [.reviews: $0] } ?? [:])
        return AnyView(DebugMainScene(services: services, selectedAppID: DebugFixtures.AppID.lumen, section: .reviews, reviews: store))
    }
}
#endif
