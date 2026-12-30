//
//  AppPreviewNextVersionTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// App Previews changed by hand while only the App Store's version is
/// there: they wait with "Create version 1.4", and go onto the copies App
/// Store Connect puts in it, never onto the App Store's.
@MainActor
@Suite("App Previews for the next version")
struct AppPreviewNextVersionTests {
    private typealias Content = AppPreviewSetPush.Content

    private let queue = ChangeQueue()
    private let appID = ScreenshotsTestFixtures.app.id

    private static func file(_ name: String) -> ProductPageScreenshotsPush.File {
        ProductPageScreenshotsPush.File(path: "/tmp/\(name)", fileName: name, fileSize: 1, checksum: "", mimeType: "video/quicktime")
    }

    private static func live(_ ids: [String]) -> LiveAppPreviewSet {
        LiveAppPreviewSet(
            id: "set", locale: "de-DE", displayType: .iPhone, previewCount: ids.count, previews: ids.map { LiveAppPreview(id: $0, fileName: "\($0).mov") }
        )
    }

    private func context(_ version: ScreenshotsVersion = ScreenshotsTestFixtures.liveVersion) -> ScreenshotsContext {
        ScreenshotPushTestFixtures.context(version: version)
    }

    /// German's set, planned on what's live.
    private func set(_ context: ScreenshotsContext, live ids: [String] = ["a", "b"]) throws -> Content {
        try #require(AppPreviewHandChange.set(
            locale: "de-DE", displayType: .iPhone, live: Self.live(ids), context: context, appID: appID, queue: queue
        ))
    }

    private func queueReplacement(_ context: ScreenshotsContext) throws -> PendingChange {
        var content = try set(context)
        content.replace(at: 0, with: Self.file("new.mov"))
        AppPreviewHandChange.queue(AppPreviewHandChange.change(content, localeName: "German", liveCount: 2), context: context, in: queue)
        return try #require(AppPreviewHandChange.queued(in: queue, appID: appID, locale: "de-DE", displayType: .iPhone))
    }

    @Test func theyWaitWithTheVersion() throws {
        let change = try queueReplacement(context())
        let creationID = NewAppVersionChangeBuilder(appID: appID).changeID(platform: "IOS")
        #expect(queue.changes.map(\.id) == [creationID, change.id])
        #expect(change.dependsOn == creationID)
        #expect(!change.isBlocked)
        let content = try #require(AppPreviewHandChange.content(of: change))
        #expect(content.localizationID == "{queuedVersion:IOS:1.4:localization:de-DE}")
        #expect(content.isFromVersionBefore == true)
    }

    @Test func aVersionThatTakesThemHasNothingToWaitFor() throws {
        let change = try queueReplacement(context(ScreenshotsTestFixtures.editableVersion))
        #expect(queue.changes.map(\.id) == [change.id])
        #expect(change.dependsOn == nil)
    }

    @Test func whileAppleHasItTheRowSaysWhy() throws {
        var context = context(ScreenshotsVersion(id: "v14", versionString: "1.4", stateTitle: "In Review", isEditable: false))
        context.lockedVersion = StoreVersionFixtures.version("1.4", .inReview)
        let change = try queueReplacement(context)
        #expect(change.blockedReason == "Apple has version 1.4. Its screenshots can change once it can.")
        #expect(queue.changes.count == 1)
    }

    // MARK: - Onto the copies

    @Test func theSamePlacesAreChangedInTheCopies() throws {
        var content = try set(context(), live: ["a", "b", "c"])
        content.replace(at: 0, with: Self.file("new.mov"))
        content.delete(at: 1)
        let copies = ["a", "b", "c"].map { AppPreviewSetPush.Original(id: "copy-\($0)", fileName: "\($0).mov") }
        let carried = try #require(content.carried(onto: copies))
        #expect(carried.slots.map(\.liveID) == [nil, "copy-c"])
        #expect(carried.slots[0].replacesID == "copy-a")
        #expect(Set(carried.deletedIDs) == ["copy-a", "copy-b"])
        #expect(carried.isFromVersionBefore == nil)
        #expect(carried.carried(onto: []) == carried, "Done once")
    }

    @Test func otherAppPreviewsArentReplaced() throws {
        let content = try set(context())
        #expect(content.carried(onto: [AppPreviewSetPush.Original(id: "copy-a", fileName: "a.mov")]) == nil)
        let others = ["x", "y"].map { AppPreviewSetPush.Original(id: $0, fileName: "\($0).mov") }
        #expect(content.carried(onto: others) == nil)
    }

    @Test func thePushDeletesTheCopyNotTheAppStores() async throws {
        var content = try set(context())
        content.replace(at: 0, with: Self.file("new.mov"))
        let transport = FakePageScreenshotsTransport(.init(existing: ("set-14", ["copy-a", "copy-b"])))
        try await AppPreviewSetPush(content).send(via: transport, readFile: { _ in Data(count: 10) }, sleep: { _ in }, copying: .immediate)
        #expect(transport.log.contains("delete copy-a"))
        #expect(!transport.log.contains("delete a"))
        #expect(transport.log.last == "reorder set-14 shot-1 copy-b")
    }

    /// A set of 3 loses the one being replaced for room, then the
    /// connection: the next push knows the two left are its copies.
    @Test func aPushThatStoppedGoesOnWithTheSameCopies() async throws {
        var content = try set(context(), live: ["a", "b", "c"])
        content.replace(at: 0, with: Self.file("new.mov"))
        let copies = ["a", "b", "c"].map { MediaSetFile(id: "copy-\($0)", fileName: "\($0).mov", state: "COMPLETE") }
        let transport = FakePageScreenshotsTransport(.init(existing: ("set-14", copies.map(\.id)), facts: copies, lostUploads: ["shot-1"], limit: 3))
        let push = AppPreviewSetPush(content)
        await #expect(throws: URLError.self) {
            try await push.send(via: transport, readFile: { _ in Data(count: 10) }, sleep: { _ in }, copying: .immediate)
        }
        #expect(transport.fileIDs == ["copy-b", "copy-c"])

        transport.reconnect()
        try await push.send(via: transport, readFile: { _ in Data(count: 10) }, sleep: { _ in })
        #expect(transport.log.last == "reorder set-14 shot-2 copy-b copy-c")

        // Everything went but the order: nothing is sent twice.
        transport.reconnect()
        try await push.send(via: transport, readFile: { _ in Data(count: 10) }, sleep: { _ in })
        #expect(!transport.log.contains { $0.hasPrefix("reserve") || $0.hasPrefix("delete") })
        #expect(transport.log.last == "reorder set-14 shot-2 copy-b copy-c")
    }

    @Test func aMissingCopyIsOnlyFineWhenTheChangeDeletesIt() throws {
        var content = try set(context(), live: ["a", "b", "c"])
        content.delete(at: 2)
        content.replace(at: 0, with: Self.file("new.mov"))
        let copies = ["a", "b"].map { AppPreviewSetPush.Original(id: "copy-\($0)", fileName: "\($0).mov") }
        #expect(content.carried(onto: copies) == nil, "Apple may still be copying the third")
        // The push deletes from the last: "a" went for room, "c" didn't yet.
        let left = ["b", "c"].map { AppPreviewSetPush.Original(id: "copy-\($0)", fileName: "\($0).mov") }
        let carried = try #require(content.carried(onto: left, canBeDeleted: true))
        #expect(carried.slots.map(\.liveID) == [nil, "copy-b"])
        #expect(carried.deletedIDs.contains("copy-c"))
        #expect(content.carried(onto: [left[1]], canBeDeleted: true) == nil, "\"b\" stays, so it can't be missing")
    }

    @Test func aCopyThatNeverComesSendsNothing() async throws {
        var content = try set(context())
        content.replace(at: 0, with: Self.file("new.mov"))
        let transport = FakePageScreenshotsTransport()
        await #expect(throws: AppPreviewSetPushError.stillCopying) {
            try await AppPreviewSetPush(content).send(via: transport, readFile: { _ in Data(count: 10) }, sleep: { _ in }, copying: .immediate)
        }
        #expect(transport.log.allSatisfy { $0.hasPrefix("preview sets") })
        await #expect(throws: AppPreviewSetPushError.otherAppPreviews) {
            try await AppPreviewSetPush(content).send(via: transport, readFile: { _ in Data(count: 10) }, sleep: { _ in })
        }
    }
}
#endif
