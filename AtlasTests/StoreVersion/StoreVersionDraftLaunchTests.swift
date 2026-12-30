//
//  StoreVersionDraftLaunchTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The next version across launches: a draft with nothing in it, one with
/// texts, and queues saved by an Atlas from before drafts.
@MainActor
@Suite("Next version across launches")
struct StoreVersionDraftLaunchTests {
    private typealias Fixtures = StoreVersionFixtures

    private let appID = StoreVersionFixtures.appID
    private let folder = FileManager.default.temporaryDirectory.appending(path: "StoreVersionDraftLaunchTests-\(UUID().uuidString)")

    /// The queue as a launch reads it.
    private func launch() -> ChangeQueue {
        ChangeQueue(
            persistence: FileChangeQueuePersistence(url: folder.appending(path: "PendingChanges.json")),
            drafts: FileStoreVersionDraftPersistence(url: folder.appending(path: "StoreVersionDrafts.json"))
        )
    }

    private func cleanUp() { try? FileManager.default.removeItem(at: folder) }

    @Test func anEmptyDraftIsStillThere() {
        defer { cleanUp() }
        let queue = launch()
        let store = Fixtures.store(queue: queue)
        #expect(store.changeNextNumber(for: appID, to: "2.0") == nil)

        let next = launch()
        #expect(next.persistenceError == nil)
        #expect(next.changes.isEmpty)
        let context = Fixtures.store(queue: next).context(for: appID)
        #expect(context?.stage == .writing)
        #expect(context?.nextNumber == "2.0")
        #expect(context?.openingTab == .next)
    }

    @Test func itsTextsAreStillThere() throws {
        defer { cleanUp() }
        let queue = launch()
        let store = Fixtures.store(queue: queue)
        store.startNextVersion(for: appID)
        let version = try #require(store.context(for: appID)?.next.local)
        queue.upsert(Fixtures.text("Reflect every week", for: version))

        let next = launch()
        #expect(next.changes.map(\.newValue) == ["Prepare for Submission", "Reflect every week"])
        #expect(next.drafts.first?.isRequested == false)
        // Emptied after the launch, the creation goes as before.
        next.discard(id: next.changes[1].id)
        #expect(next.changes.isEmpty)
        #expect(launch().drafts.count == 1)
    }

    @Test func aDraftGivenUpDoesntComeBack() {
        defer { cleanUp() }
        let store = Fixtures.store(queue: launch())
        store.startNextVersion(for: appID)
        store.discardNextVersion(for: appID)
        #expect(launch().drafts.isEmpty)
    }

    /// Before drafts, a new version was in the queue because someone asked
    /// for it.
    @Test func aVersionQueuedByAnOlderAtlasWasAskedFor() {
        let version = NewAppVersion(versionString: "1.4", platform: "IOS")
        let creation = NewAppVersionChangeBuilder(appID: appID).change(for: version, showsPlatform: false, source: Fixtures.client)
        let queue = ChangeQueue(changes: [creation])
        #expect(queue.drafts.count == 1)
        #expect(queue.drafts.first?.isRequested == true)
        #expect(queue.changes == [creation])
    }

    /// Its push made the version and some texts failed: they still wait for
    /// it, and it isn't created again.
    @Test func textsLeftByAPushKeepWaiting() {
        let version = QueuedAppVersion(appID: appID, version: NewAppVersion(versionString: "1.4", platform: "IOS"))
        let text = Fixtures.text("Reflect every week", for: version)
        let queue = ChangeQueue(changes: [text])
        #expect(queue.drafts.first?.isCreated == true)
        #expect(queue.changes == [text])
    }
}
