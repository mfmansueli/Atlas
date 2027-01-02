//
//  ScreenshotsContext+Watch.swift
//  Atlas
//

import Foundation

/// Apple Watch screenshots are wanted once the version's build carries a
/// watch app, whether or not the assistant reported the project.
@MainActor
extension ScreenshotsContext {
    /// Reads, with `load`, whether the version's build has an Apple Watch
    /// app. A failure leaves it false: the watch then shows only when the
    /// project's report, a plan or a live set says so.
    mutating func readWatchApp(_ load: (String) async throws -> Bool) async {
        guard let id = version.id else { return }
        hasWatchApp = await (try? load(id)) ?? false
    }

    /// Reads, with `load`, whether that build has nothing but the watch app.
    /// Only a build with one is asked about, and a failure leaves it false:
    /// the app then keeps asking for iPhone screenshots, as Apple does.
    mutating func readWatchOnly(_ load: (String) async throws -> Bool) async {
        isWatchOnly = false
        guard hasWatchApp, family == .iOS, let id = version.id else { return }
        isWatchOnly = await (try? load(id)) ?? false
    }
}
