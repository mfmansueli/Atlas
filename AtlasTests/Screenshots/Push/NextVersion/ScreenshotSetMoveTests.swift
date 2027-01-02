//
//  ScreenshotSetMoveTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// A set planned on the App Store's version, found again in the next one:
/// the same places under the new IDs, and only when it's the same set.
@MainActor
@Suite("Screenshot set moved to the next version")
struct ScreenshotSetMoveTests {
    private typealias Fixtures = NextVersionImageFixtures

    @Test func everyPlaceGetsTheNewVersionsIDs() throws {
        var group = Fixtures.group(live: 3, slots: [1])
        group.arrangement = [.keep(liveID: "live-de-DE-2"), .upload(itemID: group.items[0].id), .keep(liveID: "live-de-DE-0")]
        group.restoredOrder = group.arrangement
        let moved = try #require(ScreenshotSetMove.moved(group, to: Fixtures.target(Fixtures.copy(count: 3))))
        #expect(moved.localizationID == "new-loc-de")
        #expect(moved.liveSet?.id == "copy-set")
        #expect(moved.liveSet?.screenshots.map(\.id) == ["copy-0", "copy-1", "copy-2"])
        #expect(moved.items.map(\.old?.id) == ["copy-1"])
        #expect(moved.arrangement == [.keep(liveID: "copy-2"), .upload(itemID: group.items[0].id), .keep(liveID: "copy-0")])
        #expect(moved.restoredOrder == moved.arrangement)
        #expect(!moved.waitsForVersion)
        #expect(moved.id == group.id, "Its rows stay the same")
    }

    @Test func aSetThatIsntTheSameOneIsLeftAlone() {
        let group = Fixtures.group(live: 3, slots: [1])
        #expect(ScreenshotSetMove.moved(group, to: Fixtures.target(Fixtures.copy(count: 2))) == nil, "Still copying")
        #expect(ScreenshotSetMove.moved(group, to: Fixtures.target(nil)) == nil)
        var other = Fixtures.copy(count: 3)
        other.screenshots[2].checksum = "someone else’s"
        #expect(ScreenshotSetMove.moved(group, to: Fixtures.target(other)) == nil)
        var target = Fixtures.target(Fixtures.copy(count: 3))
        target.localizations = [:]
        #expect(ScreenshotSetMove.moved(group, to: target) == nil, "The language isn't there yet")
    }

    @Test func aNewSetNeedsOnlyTheLanguage() throws {
        let moved = try #require(ScreenshotSetMove.moved(Fixtures.group(live: 0, slots: [0]), to: Fixtures.target(nil)))
        #expect(moved.localizationID == "new-loc-de")
        #expect(moved.liveSet == nil)
    }

    /// Screenshots appeared where the plan saw none.
    @Test func aNewSetThatIsThereByThenIsntReplaced() {
        #expect(ScreenshotSetMove.moved(Fixtures.group(live: 0, slots: [0]), to: Fixtures.target(Fixtures.copy(count: 1))) == nil)
    }
}
#endif
