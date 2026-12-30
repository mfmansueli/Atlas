//
//  ScreenshotPushRunLibraryTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// iPhone Duo's screenshots go in the App Asset Library: uploaded, placed
/// once Apple has processed them, and what they replace taken off after
/// that. A set still of the old type moves whole, or not at all.
@MainActor
@Suite("Screenshot push · App Asset Library")
struct ScreenshotPushRunLibraryTests {
    private typealias Library = ScreenshotLibraryTestFixtures

    private func names(on library: FakeAssetLibrary) -> [String] {
        library.placements(on: "loc-ar-SA").compactMap(\.assetID)
    }

    // MARK: - New sets

    @Test func aNewSetIsUploadedOnceAndPlacedInOrder() async throws {
        let transport = FakeScreenshotUploadTransport()
        let library = Library.library()
        let run = await ScreenshotPushTestFixtures.push([Library.plan(live: nil, slots: [0, 1])], environment: Library.environment(transport, library: library))

        #expect(run.title == "All 2 images pushed")
        #expect(transport.log.isEmpty, "Nothing goes to a set of the old type")
        #expect(library.placements(on: "loc-ar-SA").map(\.placementGroup) == [Library.group, Library.group])
        #expect(names(on: library) == ["image-1", "image-2"])
        let name = try #require(library.referenceNames.first)
        #expect(name.hasPrefix("ar-SA · Duo 1 · "))
        #expect(ScreenshotLibraryName.checksum(in: name) == ScreenshotPNG.checksum(ScreenshotPushTestFixtures.png))
        #expect(run.items.first?.checksum == ScreenshotPNG.checksum(ScreenshotPushTestFixtures.png))
        let placing = try #require(library.log.firstIndex { $0.hasPrefix("place image-1") })
        #expect(library.log[..<placing].count { $0 == "state image-1" } == 2, "It's placed after Apple processed it")
    }

    @Test func theOtherDevicesKeepTheirSets() async {
        let transport = FakeScreenshotUploadTransport()
        let library = Library.library()
        let plan = ScreenshotPushTestFixtures.plan([ScreenshotPushTestFixtures.group(.arabic, live: nil, slots: [0])])
        _ = await ScreenshotPushTestFixtures.push([plan], environment: Library.environment(transport, library: library))
        #expect(library.log.isEmpty)
        #expect(transport.log.first == "create-set APP_IPHONE_67 loc-ar-SA")
    }

    /// Reference data without the device: the old type still works.
    @Test func anAppWithoutTheGroupKeepsTheOldType() async {
        let transport = FakeScreenshotUploadTransport()
        let library = FakeAssetLibrary()
        let run = await ScreenshotPushTestFixtures.push([Library.plan(live: nil, slots: [0])], environment: Library.environment(transport, library: library))
        #expect(run.title == "1 image pushed")
        #expect(transport.log.first == "create-set APP_IPHONE_DUO loc-ar-SA")
        #expect(!library.log.contains { $0.hasPrefix("reserve") })
    }

    // MARK: - Sets in the library

    @Test func aReplacedScreenshotComesOffAfterTheNewOneIsPlaced() async throws {
        let transport = FakeScreenshotUploadTransport()
        let library = Library.library(placed: 3)
        let plan = Library.plan(live: Library.librarySet(3), slots: [1])
        let run = await ScreenshotPushTestFixtures.push([plan], environment: Library.environment(transport, library: library))

        #expect(run.title == "1 image pushed")
        #expect(names(on: library) == ["image-old-0", "image-1", "image-old-2"])
        let placed = try #require(library.log.firstIndex { $0.hasPrefix("place") })
        let deleted = try #require(library.log.firstIndex(of: "delete placed-1"))
        #expect(placed < deleted)
        #expect(run.items.first?.backup != nil, "The one it replaced is kept on this Mac")
        #expect(transport.log.isEmpty)
    }

    /// A full group takes no eleventh: the old one goes first, once the new
    /// one is processed.
    @Test func aFullSetMakesRoom() async throws {
        let library = Library.library(placed: 10)
        let plan = Library.plan(live: Library.librarySet(10), slots: [9])
        let run = await ScreenshotPushTestFixtures.push([plan], environment: Library.environment(FakeScreenshotUploadTransport(), library: library))
        #expect(run.title == "1 image pushed")
        #expect(names(on: library).count == 10)
        #expect(names(on: library).last == "image-1")
        let deleted = try #require(library.log.firstIndex(of: "delete placed-9"))
        #expect(library.log[..<deleted].last == "state image-1")
    }

    @Test func screenshotsThePushHasntSeenStopIt() async throws {
        let library = Library.library(placed: 2)
        let run = await ScreenshotPushTestFixtures.push(
            [Library.plan(live: nil, slots: [0])], environment: Library.environment(FakeScreenshotUploadTransport(), library: library)
        )
        let text = try #require(run.items.first?.status.failureText)
        #expect(text.hasPrefix("App Store Connect has new iPhone Duo screenshots for Arabic. Refresh, review and push again."))
        #expect(names(on: library) == ["image-old-0", "image-old-1"])
    }

    @Test func anImageAppleCantProcessLeavesTheOldOne() async throws {
        let detail = AssetLibraryStateDetail(code: "IMAGE_ALPHA_NOT_ALLOWED", message: nil)
        let library = Library.library(.init(processingFailures: ["ar-SA_iPhone Duo_1": detail]), placed: 1)
        let plan = Library.plan(live: Library.librarySet(1), slots: [0])
        let run = await ScreenshotPushTestFixtures.push([plan], environment: Library.environment(FakeScreenshotUploadTransport(), library: library))
        #expect(names(on: library) == ["image-old-0"])
        let text = try #require(run.items.first?.status.failureText)
        #expect(text.contains("The current screenshot stays."))
        #expect(text.contains("IMAGE_ALPHA_NOT_ALLOWED"))

        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.title == "1 image pushed")
        #expect(names(on: library) == ["image-2"], "Uploaded again, then the old one went")
    }

    /// Still processing when the checks run out: it isn't on the page, and
    /// a retry places it without sending it again.
    @Test func anImageStillProcessingIsPlacedByTheRetry() async {
        let library = Library.library(.init(stuck: ["ar-SA_iPhone Duo_1"]), placed: 1)
        let plan = Library.plan(live: Library.librarySet(1), slots: [0])
        let run = await ScreenshotPushTestFixtures.push([plan], environment: Library.environment(FakeScreenshotUploadTransport(), library: library))
        #expect(run.items.first?.status.failureText == "Not on the page yet: Apple is still processing it. Retry in a few minutes.")
        #expect(names(on: library) == ["image-old-0"])

        library.finishProcessing("ar-SA_iPhone Duo_1")
        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.title == "1 image pushed")
        #expect(library.log.count { $0.hasPrefix("reserve") } == 1)
        #expect(names(on: library) == ["image-1"])
    }

    /// The answer to placing it is lost: it's on the page all the same, and
    /// a retry finds it there instead of placing it twice.
    @Test func aPlacementWithoutAnAnswerIsntMadeTwice() async {
        let library = Library.library(.init(unansweredPlacements: ["ar-SA_iPhone Duo_1"]), placed: 1)
        let plan = Library.plan(live: Library.librarySet(1), slots: [0])
        let run = await ScreenshotPushTestFixtures.push([plan], environment: Library.environment(FakeScreenshotUploadTransport(), library: library))
        #expect(run.failedCount == 1)
        #expect(names(on: library) == ["image-old-0", "image-1"])

        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.title == "1 image pushed")
        #expect(library.log.count { $0.hasPrefix("place ") } == 1)
        #expect(names(on: library) == ["image-1"])
    }

    // MARK: - Sets of the old type

    @Test func anOldSetMovesWithItsOtherScreenshots() async {
        let transport = FakeScreenshotUploadTransport()
        let library = Library.library()
        let plan = Library.plan(live: Library.oldSet(3), slots: [1])
        #expect(plan.groups[0].movesToLibrary)
        #expect(plan.groups[0].movedCount == 2)
        let run = await ScreenshotPushTestFixtures.push([plan], environment: Library.environment(transport, library: library))

        #expect(run.title == "1 image pushed")
        // The new image is image-1; the first and the third moved after it.
        #expect(names(on: library) == ["image-2", "image-1", "image-3"])
        #expect(library.uploaded("image-2") == Data("file of live-ar-SA-0".utf8))
        #expect(library.log.last { $0.hasPrefix("order") }?.hasPrefix("order \(Library.group)") == true)
        #expect(Set(transport.log) == ["delete live-ar-SA-0", "delete live-ar-SA-1", "delete live-ar-SA-2"])
        #expect(run.sets.values.first?.note == nil)
    }

    /// The old set is touched only once everything is on the page.
    @Test func aRefusedPlacementLeavesTheOldSetAsItWas() async throws {
        let transport = FakeScreenshotUploadTransport()
        let library = Library.library(.init(refusedPlacements: ["old-2"]))
        let plan = Library.plan(live: Library.oldSet(3), slots: [1])
        let run = await ScreenshotPushTestFixtures.push([plan], environment: Library.environment(transport, library: library))

        #expect(run.failedCount == 1)
        let text = try #require(run.items.first?.status.failureText)
        #expect(text.hasPrefix("The current screenshots couldn’t move to the App Asset Library, so nothing changed. Try again."))
        #expect(transport.log.isEmpty)
        #expect(names(on: library).isEmpty, "What was placed came off again")

        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.title == "1 image pushed")
        #expect(names(on: library).count == 3)
        #expect(library.log.count { $0.hasPrefix("reserve") } == 3, "Nothing is uploaded twice")
        #expect(transport.log.count == 3)
    }

    /// What was placed can't come off either: the set says so, and the retry
    /// clears the page and moves the whole set.
    @Test func aMoveCutHalfwayStartsOver() async {
        let transport = FakeScreenshotUploadTransport()
        let library = Library.library(.init(refusedPlacements: ["old-2"], losesFirstDelete: true))
        let plan = Library.plan(live: Library.oldSet(3), slots: [1])
        let run = await ScreenshotPushTestFixtures.push([plan], environment: Library.environment(transport, library: library))
        #expect(run.failedCount == 1)
        #expect(transport.log.isEmpty)
        #expect(names(on: library) == ["image-2", "image-1"])
        #expect(PushProgressNote.sets(of: run).map(\.text) == [
            "Arabic · iPhone Duo: Some new screenshots stayed on the page beside the old ones. Retry to finish.",
        ])

        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.title == "1 image pushed")
        #expect(names(on: library) == ["image-2", "image-1", "image-3"])
        #expect(run.sets.values.first?.note == nil)
        #expect(Set(transport.log) == ["delete live-ar-SA-0", "delete live-ar-SA-1", "delete live-ar-SA-2"])
    }

    /// The answer to the last placement is lost: it comes off with the
    /// others, so the old set stays alone on the page until the retry.
    @Test func aMoveWithoutAnAnswerLeavesNothingBehind() async {
        let transport = FakeScreenshotUploadTransport()
        let library = Library.library(.init(unansweredPlacements: ["old-2"]))
        let plan = Library.plan(live: Library.oldSet(3), slots: [1])
        let run = await ScreenshotPushTestFixtures.push([plan], environment: Library.environment(transport, library: library))
        #expect(run.failedCount == 1)
        #expect(names(on: library).isEmpty)
        #expect(transport.log.isEmpty)

        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.title == "1 image pushed")
        #expect(names(on: library) == ["image-2", "image-1", "image-3"])
    }

    /// One image of two fails: the set stays as it was, and Retry sends the
    /// failed one and places both.
    @Test func anOldSetWaitsForEveryImage() async {
        let transport = FakeScreenshotUploadTransport()
        let detail = AssetLibraryStateDetail(code: "IMAGE_TOOL_FAILURE", message: nil)
        let library = Library.library(.init(processingFailures: ["ar-SA_iPhone Duo_2": detail]))
        let run = await ScreenshotPushTestFixtures.push(
            [Library.plan(live: Library.oldSet(2), slots: [0, 1])], environment: Library.environment(transport, library: library)
        )
        #expect(run.items[0].status == .notSent("Waiting: another image in this set didn’t go."))
        #expect(run.items[1].status.isFailure)
        #expect(transport.log.isEmpty)
        #expect(names(on: library).isEmpty)

        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.title == "All 2 images pushed")
        #expect(names(on: library).count == 2)
        #expect(Set(transport.log) == ["delete live-ar-SA-0", "delete live-ar-SA-1"])
    }

    /// By hand: one replaced, one deleted, one kept at the end. The replaced
    /// one fails first: nothing changes, and Retry does all of it.
    @Test func anOldSetChangedByHandMovesOnTheRetryToo() async {
        let transport = FakeScreenshotUploadTransport()
        let detail = AssetLibraryStateDetail(code: "IMAGE_TOOL_FAILURE", message: nil)
        let library = Library.library(.init(processingFailures: ["ar-SA_iPhone Duo_1": detail]))
        let live = Library.oldSet(3)
        var group = ScreenshotPushTestFixtures.group(.arabic, display: .iPhoneDuo, live: live, slots: [0])
        let cell = ScreenshotCellKey(locale: "ar-SA", displayType: .iPhoneDuo, slot: 1)
        let delete = ScreenshotPlanItem(
            appID: ScreenshotPushTestFixtures.app.id, cell: cell, slotName: "", content: .delete, old: live.screenshots[1], source: .you
        )
        group.arrangement = [.keep(liveID: live.screenshots[2].id), .upload(itemID: group.items[0].id)]
        group.items.append(delete)
        #expect(group.movedCount == 1)
        let run = await ScreenshotPushTestFixtures.push(
            [ScreenshotPushTestFixtures.plan([group])], environment: Library.environment(transport, library: library)
        )
        #expect(run.items[0].status.isFailure)
        #expect(run.items[1].status == .notSent("Waiting: another image in this set didn’t go."))
        #expect(transport.log.isEmpty)

        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.items.allSatisfy { $0.status == .done })
        // image-1 failed; image-2 is the new one, image-3 the kept one.
        #expect(names(on: library) == ["image-3", "image-2"])
        #expect(Set(transport.log) == ["delete live-ar-SA-0", "delete live-ar-SA-1", "delete live-ar-SA-2"])
    }

    /// Only a delete by hand, nothing to upload: the old set keeps its type.
    @Test func anOldSetThatOnlyLosesAScreenshotStays() async {
        let transport = FakeScreenshotUploadTransport()
        let library = Library.library()
        let live = Library.oldSet(2)
        var group = ScreenshotPushTestFixtures.group(.arabic, display: .iPhoneDuo, live: live, slots: [])
        let cell = ScreenshotCellKey(locale: "ar-SA", displayType: .iPhoneDuo, slot: 1)
        group.items = [ScreenshotPlanItem(
            appID: ScreenshotPushTestFixtures.app.id, cell: cell, slotName: "", content: .delete, old: live.screenshots[1], source: .you
        )]
        group.arrangement = [.keep(liveID: live.screenshots[0].id)]
        #expect(!group.movesToLibrary)
        _ = await ScreenshotPushTestFixtures.push(
            [ScreenshotPushTestFixtures.plan([group])], environment: Library.environment(transport, library: library)
        )
        #expect(library.log.isEmpty)
        #expect(transport.log == ["delete live-ar-SA-1"])
    }
}
#endif
