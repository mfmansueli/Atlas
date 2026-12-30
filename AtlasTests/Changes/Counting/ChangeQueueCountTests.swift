//
//  ChangeQueueCountTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The one number everything says about the queue: "Create version 2.0" is
/// a step of the push that sends what goes in it, not a change.
@MainActor
@Suite("ChangeQueue · how many changes")
struct ChangeQueueCountTests {
    private typealias Fixtures = NewVersionPushFixtures

    private let queue = ChangeQueue()
    private static let texts = [
        Fixtures.whatsNew, Fixtures.localized("keywords", "diary,mood"), Fixtures.localized("description", "A private diary."),
    ]

    @Test func threeTextsAndTheirVersionAreThree() {
        queue.upsert(contentsOf: Self.texts)
        #expect(queue.changes.count == 4, "The row is there")
        #expect(queue.versionSteps == [Fixtures.creation.id])
        #expect(queue.totalCount == 3)
        #expect(queue.count(for: "app1") == 3)
        #expect(queue.count(for: "app1", section: .storePage) == 3)
        #expect(queue.counted(queue.changes).map(\.id) == Self.texts.map(\.id))
    }

    @Test func aVersionAskedForOnItsOwnIsOne() {
        queue.upsert(Fixtures.creation)
        #expect(queue.versionSteps.isEmpty)
        #expect(queue.count(for: "app1") == 1)

        queue.upsert(Fixtures.whatsNew)
        #expect(queue.count(for: "app1") == 1, "The text is the change now")
        queue.discard(id: Fixtures.whatsNew.id)
        #expect(queue.count(for: "app1") == queue.changes.count)
    }

    /// Screenshots aren't in the queue: what counts them adds them.
    @Test func aVersionOnlyForImagesIsNone() {
        queue.imagesWait(for: Fixtures.queued)
        #expect(queue.changes.map(\.id) == [Fixtures.creation.id])
        #expect(queue.count(for: "app1") == 0)
        #expect(PushQueueSnapshot(changes: queue.changes, versionSteps: queue.versionSteps, imageCount: 5, extras: []).count == 5)
    }

    @Test func anotherAppsVersionIsItsOwn() {
        queue.upsert(contentsOf: Self.texts)
        queue.upsert(NewAppVersionChangeBuilder(appID: "app2").change(for: Fixtures.version, showsPlatform: false))
        #expect(queue.count(for: "app2") == 1)
        #expect(queue.totalCount == 4)
    }

    /// Of some of the changes: a section or a source without the texts
    /// doesn't make the version one of its changes.
    @Test func partOfTheQueueFollowsTheWholeQueue() {
        queue.upsert(contentsOf: Self.texts)
        #expect(queue.count(of: queue.changes.filter { $0.id == Fixtures.creation.id }) == 0)
    }

    /// What a push sends is another matter: alone, the version is what it
    /// sends.
    @Test func inAListTheVersionCountsWhenNothingWaitsForIt() {
        #expect(ChangeCount.counted([Fixtures.creation]).count == 1)
        #expect(ChangeCount.counted([Fixtures.creation, Fixtures.whatsNew]).map(\.id) == [Fixtures.whatsNew.id])
        #expect(ChangeCount.counted([Fixtures.creation], imagesWaitFor: [Fixtures.creation.id]).isEmpty)
        #expect(ChangeCount.counted([PushFixtures.price("BRA")]).count == 1)
    }
}
