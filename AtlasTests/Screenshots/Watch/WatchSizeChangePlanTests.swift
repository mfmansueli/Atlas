//
//  WatchSizeChangePlanTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Apple Watch screenshots changed to another size by hand: the new ones go
/// in the set of their size, and the old set's group only deletes what the
/// person deleted or replaced, as the page says.
@MainActor
@Suite("Apple Watch size change · plan")
struct WatchSizeChangePlanTests {
    private typealias Fixtures = WatchSizeChangeFixtures
    private typealias Files = ScreenshotHandTestFiles

    private let series7 = Fixtures.live(Fixtures.liveSet(.series7))

    private func deleted(_ group: ScreenshotPlanGroup?) -> [String] {
        group?.items.filter { $0.content == .delete }.compactMap(\.old?.id) ?? []
    }

    @Test func everythingDeletedLeavesTheOldSetAfterTheNewOne() throws {
        let plan = Fixtures.plan(Fixtures.everythingDeleted(), live: series7)
        try #require(plan.groups.count == 2)
        let (new, old) = (plan.groups[0], plan.groups[1])
        #expect(new.watchType == .ultra)
        #expect(new.items.map(\.content.handFile?.id) == ["a", "b"])
        #expect(new.replacement == nil)
        #expect(!new.showsPrimary)
        #expect(old.watchType == .series7)
        #expect(old.liveSet?.id == "set-APP_WATCH_SERIES_7")
        #expect(deleted(old) == ["APP_WATCH_SERIES_7-0", "APP_WATCH_SERIES_7-1", "APP_WATCH_SERIES_7-2"])
        #expect(old.items.count == 3)
        #expect(old.replacement == ScreenshotSetReplacement(groupID: new.id, liveSet: nil))
    }

    @Test func thePageShowsWhatThePushDeletes() {
        let document = Fixtures.everythingDeleted()
        let page = Fixtures.page(document, live: series7)
        let marked = page.filter { $0.state == .willBeDeleted }
        let group = Fixtures.plan(document, live: series7).groups.last
        #expect(marked.compactMap(\.live?.id) == deleted(group))
        #expect(marked.compactMap(\.hand?.slotID) == group?.items.compactMap(\.handSlotID))
        #expect(page.count { $0.state == .handNew } == 2)
    }

    @Test func aKeptScreenshotStaysInTheOldSet() {
        let document = Fixtures.document(start: series7) { set in
            set.replace(position: 0, with: Files.file("a", size: Fixtures.ultra))
            set.delete(position: 1)
        }
        let groups = Fixtures.plan(document, live: series7).groups
        #expect(groups.first?.watchType == .ultra)
        #expect(groups.first?.items.map(\.content.handFile?.id) == ["a"])
        #expect(deleted(groups.last) == ["APP_WATCH_SERIES_7-0", "APP_WATCH_SERIES_7-1"])
        let page = Fixtures.page(document, live: series7)
        #expect(page.map(\.state) == [.handReplaced, .willBeDeleted, .uploadedByHand])
    }

    @Test func aScreenshotTheSetNeverListedStays() {
        let started = Fixtures.live(Fixtures.liveSet(.series7, count: 2))
        let document = Fixtures.document(start: started) { set in
            set.deleteAll()
            set.add([Files.file("a", size: Fixtures.ultra)])
        }
        // A third in the old set, and one in the new size's, put there since.
        let live = Fixtures.live(Fixtures.liveSet(.series7), Fixtures.liveSet(.ultra, count: 1))
        let groups = Fixtures.plan(document, live: live).groups
        #expect(groups.first?.watchType == .ultra)
        #expect(deleted(groups.first).isEmpty)
        #expect(deleted(groups.last) == ["APP_WATCH_SERIES_7-0", "APP_WATCH_SERIES_7-1"])
    }

    /// A place added by hand goes at once when it's deleted: the set notes
    /// its file, which an earlier push put live.
    @Test func aFileFromAnEarlierPushLeavesToo() {
        let document = Fixtures.document(start: LiveScreenshots()) { set in
            set.add([Files.file("old", size: Fixtures.series7)])
            set.deleteAll()
            set.add([Files.file("a", size: Fixtures.ultra)])
        }
        let live = Fixtures.live(Fixtures.liveSet(.series7, checksums: ["sum-old", "someone-elses"]))
        #expect(deleted(Fixtures.plan(document, live: live).groups.last) == ["APP_WATCH_SERIES_7-0"])
    }

    @Test func languagesNobodyTouchedStayAsTheyAre() {
        let live = Fixtures.live(Fixtures.liveSet(.series7), Fixtures.liveSet(.series7, locale: "fr-FR"))
        let plan = ScreenshotPushPlanner().plan(ScreenshotPushTestFixtures.input(document: Fixtures.everythingDeleted(), live: live))
        #expect(!plan.groups.contains { $0.displayType == .watch && $0.locale.code == "fr-FR" })
    }

    @Test func nothingLeavesWithoutSomethingInItsPlace() {
        let document = Fixtures.everythingDeleted()
        var state = ScreenshotPushState()
        let uploads = Fixtures.plan(document, live: series7).groups[0].items
        state.keptHand = Dictionary(uploads.map { ($0.id, $0.handFingerprint ?? "") }) { first, _ in first }
        let plan = Fixtures.plan(document, live: series7, state: state)
        #expect(plan.groups.isEmpty)
        #expect(plan.kept.count { $0.content == .delete } == 3)
    }

    @Test func aDiscardedDeleteStays() throws {
        let document = Fixtures.everythingDeleted()
        let first = try #require(Fixtures.plan(document, live: series7).groups.last?.items.first)
        let state = ScreenshotPushState(keptHand: [first.id: "APP_WATCH_SERIES_7-0"])
        let plan = Fixtures.plan(document, live: series7, state: state)
        #expect(deleted(plan.groups.last) == ["APP_WATCH_SERIES_7-1", "APP_WATCH_SERIES_7-2"])
    }

    // MARK: - IDs

    @Test func theTwoSetsHaveIDsOfTheirOwn() {
        // A place deleted in each: the same position, two sets.
        let live = Fixtures.live(Fixtures.liveSet(.series7), Fixtures.liveSet(.ultra, checksums: ["sum-before"]))
        var document = Fixtures.everythingDeleted()
        var set = document.handSetOrStart(locale: "de-DE", displayType: .watch, live: live)
        set.removedFiles = ["sum-before"]
        document.setHandSet(set, locale: "de-DE", displayType: .watch)
        let groups = Fixtures.plan(document, live: live).groups
        let items = groups.flatMap(\.items)
        #expect(Set(groups.map(\.id)).count == 2)
        #expect(items.count { $0.content == .delete && $0.cell.slot == 0 } == 2)
        #expect(Set(items.map(\.id)).count == items.count)
    }

    @Test func otherDevicesIDsStay() throws {
        let plan = ScreenshotPushPlanner().plan(ScreenshotPushTestFixtures.input())
        let group = try #require(plan.groups.first { $0.displayType == .iPhone })
        #expect(group.id == "\(plan.appID)|\(group.locale.code)|APP_IPHONE_67")
        #expect(plan.items.allSatisfy { $0.watchType == nil })
        var set = ScreenshotHandTestFiles.templateSet()
        set.replace(position: 0, with: Files.file("a"))
        set.replace(position: 0, with: Files.file("b"))
        #expect(set.removedFiles == nil)
    }

    // MARK: - The next version

    @Test func theOldSetIsFoundAgainInTheNextVersion() throws {
        let old = try #require(Fixtures.plan(Fixtures.everythingDeleted(), live: series7).groups.last)
        var copy = Fixtures.liveSet(.series7)
        copy.id = "copy"
        copy.screenshots = copy.screenshots.map { shot in
            var shot = shot
            shot.id = "copy-\(shot.id)"
            return shot
        }
        let target = ScreenshotSetMove.Target(localizations: [.german: "new-loc"], live: Fixtures.live(Fixtures.liveSet(.ultra), copy))
        let moved = try #require(ScreenshotSetMove.moved(old, to: target))
        #expect(moved.id == old.id)
        #expect(moved.liveSet?.id == "copy")
        #expect(deleted(moved) == ["copy-APP_WATCH_SERIES_7-0", "copy-APP_WATCH_SERIES_7-1", "copy-APP_WATCH_SERIES_7-2"])
        #expect(moved.replacement?.groupID == old.replacement?.groupID)
    }
}
#endif
