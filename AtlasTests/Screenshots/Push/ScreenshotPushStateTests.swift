//
//  ScreenshotPushStateTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Discards and queued restores, kept per app between launches.
@MainActor
@Suite("ScreenshotPushState")
struct ScreenshotPushStateTests {
    private func request(_ locale: String, backupID: String = "b1", positions: [Int] = [0, 1]) -> ScreenshotRestoreRequest {
        let images = positions.map { position in
            ScreenshotBackupImage(
                backupID: backupID, locale: locale, displayType: .iPhone, position: position, liveID: "l\(position)", fileName: "",
                checksum: nil, pixelSize: nil, origin: .uploadedByHand
            )
        }
        return ScreenshotRestoreRequest(locale: locale, backupID: backupID, backupDate: .now, images: images)
    }

    @Test func queueingAgainReplacesALocalesRestore() {
        var state = ScreenshotPushState()
        state.queue(request("de-DE"))
        state.queue(request("de-DE", backupID: "b2", positions: [0]))
        state.queue(request("ja"))
        #expect(state.restores.map(\.id) == ["de-DE|b2", "ja|b1"])
        #expect(state.restore(for: "de-DE")?.images.count == 1)
    }

    @Test func anotherRestoreForgetsTheDiscardsOfTheOneBefore() {
        var state = ScreenshotPushState()
        let german = request("de-DE")
        state.queue(german)
        state.keptRestores.insert(german.images[0].id)
        state.queue(request("de-DE", backupID: "b2"))
        #expect(state.keptRestores.isEmpty)
        #expect(state.restores.map(\.id) == ["de-DE|b2"])
    }

    /// Apple Watch's goes back in every language, beside what each restores
    /// of its other devices.
    @Test func anAppleWatchRestoreLeavesTheOtherDevicesRestore() {
        var state = ScreenshotPushState()
        var watch = request("de-DE", positions: [])
        watch.watchTypes = [.series7]
        watch.onlyOn = .watch
        watch.pinsLocale = false
        state.queue(request("de-DE"))
        state.queue(watch)
        #expect(state.restores.map(\.id) == ["de-DE|b1", "de-DE|b1|APP_WATCH_ULTRA"])
        #expect(state.restore(for: "de-DE", on: .watch) == watch)
        #expect(state.restore(for: "de-DE", on: .iPad) == nil)
        // The template still makes German's other screenshots: no pin keeps
        // this restore waiting.
        #expect(state.pruneRestores { _ in false })
        #expect(state.restores == [watch])
    }

    @Test func aRestoreWithEverythingDiscardedWaitsForNothing() {
        var state = ScreenshotPushState()
        let german = request("de-DE")
        state.queue(german)
        #expect(state.isRestoring("de-DE", on: .iPhone))
        #expect(!state.isRestoring("de-DE", on: .iPad))
        #expect(!state.isRestoring("ja", on: .iPhone))
        state.keptRestores = Set(german.images.map(\.id))
        #expect(!state.isRestoring("de-DE", on: .iPhone))
    }

    @Test func restoresForUnpinnedLocalesArePruned() {
        var state = ScreenshotPushState()
        state.queue(request("de-DE"))
        state.queue(request("ja"))
        #expect(state.pruneRestores { $0 == "ja" })
        #expect(state.restores.map(\.locale) == ["ja"])
        #expect(!state.pruneRestores { _ in true })
    }

    @Test func theFileStoreRoundTrips() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "ScreenshotPushStateTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = FileScreenshotPushStateStore(root: root)
        #expect(store.state(appID: "app1").isEmpty)
        var state = ScreenshotPushState()
        state.kept[ScreenshotCellKey(locale: "de-DE", displayType: .iPhone, slot: 2)] = RenderKey(rawValue: "abc")
        state.queue(request("ja"))
        try store.save(state, appID: "app1")
        #expect(FileManager.default.fileExists(atPath: root.appending(path: "app1/push-state.json").path()))
        #expect(store.state(appID: "app1").kept == state.kept)
        #expect(store.state(appID: "app1").restores.map(\.id) == ["ja|b1"])
        #expect(store.state(appID: "app2").isEmpty)
    }
}
