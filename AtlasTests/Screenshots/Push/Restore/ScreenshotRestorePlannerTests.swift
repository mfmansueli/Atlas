//
//  ScreenshotRestorePlannerTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Restore Previous Screenshots… on a set a push only partly changed: the
/// kept screenshots go back in their places, and nothing else of the set
/// leaves but what Atlas put there since.
@MainActor
@Suite("Screenshot restore · one set")
struct ScreenshotRestorePlannerTests {
    private typealias Fixtures = ScreenshotPushTestFixtures

    private static let day = ScreenshotsSampleData.liveDate
    /// German's iPhone set before the push: `live-de-DE-0`…`-4`.
    private let before = Fixtures.liveSet(.german, count: 5).screenshots

    private func image(_ position: Int, in set: [LiveScreenshot], notesSet: Bool = true) -> ScreenshotBackupImage {
        ScreenshotBackupImage(
            backupID: "b1", locale: "de-DE", displayType: .iPhone, position: position, liveID: set[position].id, fileName: "kept-\(position).png",
            checksum: set[position].checksum, origin: .uploadedByHand, setBefore: notesSet ? set.map(ScreenshotBackupImage.Neighbor.init) : nil
        )
    }

    /// A screenshot Atlas rendered and pushed.
    private func render(_ name: String) -> LiveScreenshot {
        LiveScreenshot(id: name, fileName: "\(name).png", checksum: "sum-\(name)")
    }

    private func result(
        _ images: [ScreenshotBackupImage], live: [LiveScreenshot], pushed: [LiveScreenshot], on date: Date = day, leftOut: Set<String> = []
    ) -> ScreenshotRestorePlanner.Result {
        var document = ScreenshotsSampleDocuments.standard
        document.scope.pin("de-DE", at: Self.day)
        document.pushed = pushed.enumerated().map { slot, shot in
            PushedRender(
                cell: ScreenshotCellKey(locale: "de-DE", displayType: .iPhone, slot: slot), renderKey: RenderKey(rawValue: shot.id),
                checksum: shot.checksum ?? "", date: date
            )
        }
        var set = Fixtures.liveSet(.german, count: 0)
        set.screenshots = live
        var state = ScreenshotPushState()
        state.keptRestores = leftOut
        let request = ScreenshotRestoreRequest(locale: "de-DE", backupID: "b1", backupDate: Self.day, images: images)
        let input = Fixtures.input(document: document, live: LiveScreenshots(screenshotSets: [set]), state: state)
        return ScreenshotRestorePlanner(input: input, request: request, locale: .german).plan(images, watchType: nil)
    }

    /// The push replaced the second of five: the other four aren't touched.
    /// Older backups don't say what was beside it, and the day of the push does.
    @Test(arguments: [true, false])
    func onlyTheReplacedOneChanges(notesSet: Bool) throws {
        var live = before
        live[1] = render("new")
        let group = try #require(result([image(1, in: before, notesSet: notesSet)], live: live, pushed: [render("new")]).group)
        #expect(group.items.map(\.old?.id) == ["new"])
        #expect(group.items.first?.oldOrigin == .template)
        #expect(group.extraLive.isEmpty)
        #expect(group.deleteCount == 1)
        #expect(group.restoredOrder == [
            .keep(liveID: "live-de-DE-0"), .upload(itemID: group.items[0].id), .keep(liveID: "new"), .keep(liveID: "live-de-DE-2"),
            .keep(liveID: "live-de-DE-3"), .keep(liveID: "live-de-DE-4"),
        ])
    }

    /// Atlas pushed the others too, days before: they were there already.
    @Test func whatAtlasPushedBeforeStays() throws {
        let group = try #require(result(
            [image(0, in: before, notesSet: false)], live: [render("new")] + before.dropFirst(),
            pushed: Array(before.dropFirst()), on: Self.day.addingTimeInterval(-86400)
        ).group)
        #expect(group.items.map(\.old) == [nil], "Nothing says Atlas put this one there since")
        #expect(group.extraLive.isEmpty)
    }

    /// Two were deleted: their neighbors moved up, and aren't replaced.
    @Test func deletedOnesGoBackBetweenTheirNeighbors() throws {
        let live = [before[0], before[3], before[4]]
        let group = try #require(result([image(1, in: before), image(2, in: before)], live: live, pushed: []).group)
        #expect(group.items.map(\.old) == [nil, nil])
        #expect(group.extraLive.isEmpty)
        #expect(group.restoredOrder == [
            .keep(liveID: "live-de-DE-0"), .upload(itemID: group.items[0].id), .upload(itemID: group.items[1].id),
            .keep(liveID: "live-de-DE-3"), .keep(liveID: "live-de-DE-4"),
        ])
    }

    @Test func whatThePushAddedLeaves() throws {
        let old = Array(before.prefix(2))
        let live = [render("a"), render("b"), render("c")]
        let group = try #require(result([image(0, in: old), image(1, in: old)], live: live, pushed: live).group)
        #expect(group.items.map(\.old?.id) == ["a", "b"])
        #expect(group.extraLive.map(\.id) == ["c"])
        #expect(group.deleteCount == 3)
    }

    @Test func whatSomeoneAddedOutsideAtlasStays() throws {
        let live = [render("a"), render("theirs")]
        let group = try #require(result([image(0, in: [before[0]])], live: live, pushed: [render("a")]).group)
        #expect(group.items.map(\.old?.id) == ["a"])
        #expect(group.extraLive.isEmpty)
    }

    /// One went back in a push that stopped halfway: the next only does the
    /// other, and doesn't take the first for something added since.
    @Test func theRestOfAHalfDoneRestoreLeavesWhatWentBack() throws {
        let old = Array(before.prefix(2))
        let back = LiveScreenshot(id: "back", fileName: "kept-0.png", checksum: "apples-own")
        let group = try #require(result([image(1, in: old)], live: [back, render("b")], pushed: [render("b")]).group)
        #expect(group.items.map(\.old?.id) == ["b"])
        #expect(group.extraLive.isEmpty)
    }

    @Test func oneLeftOutKeepsWhatsInItsPlace() throws {
        let old = Array(before.prefix(2))
        let live = [render("a"), render("b")]
        let images = [image(0, in: old), image(1, in: old)]
        let result = result(images, live: live, pushed: live, leftOut: [images[0].id])
        let group = try #require(result.group)
        #expect(result.kept.map(\.old?.id) == ["a"])
        #expect(group.items.map(\.old?.id) == ["b"])
        #expect(group.extraLive.isEmpty)
        #expect(group.restoredOrder?.first == .keep(liveID: "a"))
    }

    @Test func everythingStillThereNeedsNothing() {
        #expect(result([image(0, in: before)], live: before, pushed: []).group == nil)
    }

    // MARK: - Pushing it

    @Test func thePushPutsThemInOrderAndDeletesNothingElse() async throws {
        let live = [before[0], before[3], before[4]]
        let group = try #require(result([image(1, in: before), image(2, in: before)], live: live, pushed: []).group)
        let transport = FakeScreenshotUploadTransport()
        let run = await Fixtures.push([Fixtures.plan([group])], environment: Fixtures.environment(transport))
        #expect(run.doneCount == 2)
        #expect(!transport.log.contains { $0.hasPrefix("delete") })
        #expect(transport.log.last == "reorder set-de-DE live-de-DE-0,shot-1,shot-2,live-de-DE-3,live-de-DE-4")
    }

    @Test func aPushNotesTheWholeSetItChanged() async throws {
        let backups = InMemoryScreenshotBackupStore()
        let plan = Fixtures.plan([Fixtures.group(.german, live: Fixtures.liveSet(.german, count: 3), slots: [1])])
        let run = await Fixtures.push([plan], environment: Fixtures.environment(FakeScreenshotUploadTransport(), backups: backups))
        let images = try #require(backups.backup(id: run.backupID, appID: Fixtures.app.id)?.images)
        #expect(images.map(\.liveID) == ["live-de-DE-1"])
        #expect(images.first?.setBefore?.map(\.liveID) == ["live-de-DE-0", "live-de-DE-1", "live-de-DE-2"])
    }
}
#endif
