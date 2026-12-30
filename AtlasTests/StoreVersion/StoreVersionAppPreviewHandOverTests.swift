//
//  StoreVersionAppPreviewHandOverTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// App Previews changed by hand follow the version they were made for, like
/// its texts: onto App Store Connect's own once it's there, and off the
/// version on the App Store, which takes none.
@MainActor
@Suite("Moving App Previews onto the next version")
struct StoreVersionAppPreviewHandOverTests {
    private typealias Fixtures = StoreVersionFixtures

    private let queue = ChangeQueue()
    private let store: StoreVersionStore
    private let appID = StoreVersionFixtures.appID
    private let creationID = "appStoreVersion.app1.IOS"

    init() {
        store = StoreVersionStore(queue: queue)
    }

    /// German's two App Previews on iPhone in the other order, on
    /// `localizationID`.
    private func change(on localizationID: String, isFromVersionBefore: Bool? = nil) -> PendingChange {
        let names = ["b", "a"]
        let content = AppPreviewSetPush.Content(
            appID: appID, localizationID: localizationID, locale: "de-DE", displayType: .iPhone,
            slots: names.map { AppPreviewSetPush.Slot(liveID: $0, fileName: "\($0).mov") }, deletedIDs: [],
            originals: names.reversed().map { AppPreviewSetPush.Original(id: $0, fileName: "\($0).mov") },
            isFromVersionBefore: isFromVersionBefore
        )
        return AppPreviewHandChange.change(content, localeName: "German", liveCount: 2)
    }

    private func queued() throws -> (change: PendingChange, content: AppPreviewSetPush.Content) {
        let change = try #require(queue.changes.first { AppPreviewHandChange.isChange($0) })
        return try (change, #require(AppPreviewHandChange.content(of: change)))
    }

    @Test func aVersionMadeInAppStoreConnectTakesThem() throws {
        store.note(Fixtures.livePages, for: appID)
        store.startNextVersion(for: appID)
        let version = try #require(store.context(for: appID)?.next.local)
        queue.upsert(version.tie(change(on: version.localizationToken(.german), isFromVersionBefore: true)))
        #expect(queue.changes.count == 2)

        store.note(Fixtures.pages(), for: appID)
        #expect(queue.changes.count == 1)
        #expect(queue.drafts.isEmpty)
        let moved = try queued()
        #expect(moved.content.localizationID == "vl-de")
        #expect(moved.content.isFromVersionBefore == true, "The push finds its copies there")
        #expect(moved.change.dependsOn == nil)
        #expect(moved.change.blockedReason == nil)
    }

    /// Queued for a version that went out before the push.
    @Test func onesForAVersionThatIsOutStartTheNext() throws {
        queue.upsert(change(on: "vl19-de"))
        store.note(Fixtures.livePages, for: appID)
        let version = try #require(store.context(for: appID)?.next.local)
        let moved = try queued()
        #expect(moved.change.dependsOn == creationID)
        #expect(moved.content.localizationID == version.localizationToken(.german))
        #expect(moved.content.isFromVersionBefore == true)
        #expect(queue.changes.contains { $0.id == creationID })
    }

    @Test func orGoToTheOneAppStoreConnectHas() throws {
        queue.upsert(change(on: "vl19-de"))
        store.note(Fixtures.pages(), for: appID)
        #expect(queue.changes.count == 1)
        let moved = try queued()
        #expect(moved.content.localizationID == "vl-de")
        #expect(moved.change.dependsOn == nil)
    }

    @Test func whileAppleHasTheVersionTheyWait() throws {
        queue.upsert(change(on: "vl-de"))
        store.note(Fixtures.pages(.inReview), for: appID)
        #expect(try queued().change.blockedReason != nil)
        store.note(Fixtures.pages(.developerRejected), for: appID)
        #expect(try queued().change.blockedReason == nil)
    }
}
