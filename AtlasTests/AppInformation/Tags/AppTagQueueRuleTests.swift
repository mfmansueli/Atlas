//
//  AppTagQueueRuleTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The queue never holds changes that together would hide every tag,
/// however they got there.
@MainActor
@Suite("App Tags in the queue")
struct AppTagQueueRuleTests {
    private typealias Support = AppTagsTestSupport
    private let two = [Support.meditation, Support.journaling]
    private let queue = ChangeQueue()

    private func change(_ tag: AppTag) -> PendingChange? { queue.change(id: Support.builder.appTagChangeID(tag.id)) }

    @Test func theNewestHideThatWouldLeaveNoneIsBlocked() throws {
        queue.upsert(Support.change(Support.meditation, toShown: false, among: two, at: 1))
        queue.upsert(Support.change(Support.journaling, toShown: false, among: two, at: 2))
        #expect(change(Support.meditation)?.isBlocked == false)
        #expect(change(Support.journaling)?.blockedReason == "Journaling is the last tag shown, so it stays. Show another one first.")

        // Without the first, the second is fine.
        try queue.discard(id: #require(change(Support.meditation)?.id))
        #expect(change(Support.journaling)?.isBlocked == false)
    }

    @Test func showingAnotherLetsItGo() {
        let mood = Support.tag("t3", "Mood Tracking", shown: false)
        let tags = two + [mood]
        queue.upsert(Support.change(Support.meditation, toShown: false, among: tags, at: 1))
        queue.upsert(Support.change(Support.journaling, toShown: false, among: tags, at: 2))
        #expect(change(Support.journaling)?.isBlocked == true)
        queue.upsert(Support.change(mood, toShown: true, among: tags, at: 3))
        #expect(change(Support.journaling)?.isBlocked == false)
    }

    @Test func aTagAppleTookOffIsBlocked() {
        queue.upsert(Support.change(Support.meditation, toShown: false, among: two))
        queue.noteAppTags([Support.journaling, Support.mood], for: Support.appID)
        #expect(change(Support.meditation)?.blockedReason == "Apple doesn’t have Meditation on this app any more. Discard this change.")
        queue.noteAppTags(two, for: Support.appID)
        #expect(change(Support.meditation)?.isBlocked == false)
    }

    /// The first went; Apple has one left, so the second has to stay.
    @Test func whatWasPushedCountsForTheOnesLeft() throws {
        let three = two + [Support.mood]
        for (index, tag) in three.enumerated() {
            queue.upsert(Support.change(tag, toShown: false, among: three, at: TimeInterval(index)))
        }
        #expect(change(Support.mood)?.isBlocked == true)
        try queue.remove(pushed: #require(change(Support.meditation)?.id))
        #expect(change(Support.journaling)?.isBlocked == false)
        #expect(change(Support.mood)?.isBlocked == true)
        #expect(change(Support.mood)?.appTag?.shownAtApple == ["t2", "t3"])
    }

    @Test func anotherAppsTagsDontCount() {
        queue.upsert(Support.change(Support.meditation, toShown: false, among: two))
        queue.noteAppTags([], for: "another")
        #expect(change(Support.meditation)?.isBlocked == false)
    }
}
